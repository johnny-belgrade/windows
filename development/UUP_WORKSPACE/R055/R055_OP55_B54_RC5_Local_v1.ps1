# BlueLite R055 OP55. One owner-local B54 run. Default is a read-only preflight plus receipt.
[CmdletBinding()]
param([switch]$Build)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root='C:\work\_UUP\B54'
$logs="$root\BlueLite_Logs"
$cache='C:\work\_UUP\B52\SourceCache.json'
$apps='C:\work\_UUP\B52\OfficialApps.aria2'
$stage='C:\work\logs\R055_20261121\OP54_20261217\Stage.json'
$journal='C:\work\logs\R055_20261121\OP55_20261217'
$claim="$journal\LocalBuild.claim"
$id=[datetime]::UtcNow.ToString('yyyyMMddTHHmmssfffffffZ')+'_'+[guid]::NewGuid().ToString('N')
$r=[ordered]@{Id=$id;PID=$PID;RequestedBuild=$Build.IsPresent;Started=$false;ChildExit=$null;State='HOLD';Root=$root;Problems=@()}
$exitCode=17
function Require([bool]$ok,[string]$reason){if(!$ok){throw $reason}}
function CheckFile([string]$path,[string]$expected){
    $file=Get-Item -LiteralPath $path -Force
    Require (!$file.PSIsContainer -and !($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) "Not a plain file $path"
    Require ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $expected) "SHA256 mismatch $path"
}
function CheckIdle {
    Require (!(Test-Path -LiteralPath $claim)) 'Earlier Build claim. Reconcile before any retry.'
    $new=@(Get-ChildItem -LiteralPath $logs -Force | Where-Object Name -notin @(
        '20261217T153555Z_43246e5b','PRE_MAX_Bootstrap_21287_27532.txt','PRE_MAX_Evidence_20261217T153555Z_43246e5b.zip'))
    Require ($new.Count -eq 0) 'New B54 evidence. Review before any retry.'
    $busy=@(Get-CimInstance Win32_Process | Where-Object {
        $_.ProcessId -ne $PID -and ($_.Name -match '^(dism(host)?|aria2c|wimlib-imagex|oscdimg)\.exe$' -or
        ($_.Name -match '^(cmd|pwsh|powershell)\.exe$' -and $_.CommandLine -match 'PRE_MAX\.cmd|Convert-UUP|\\B54\\Run\.ps1'))
    })
    Require (!$busy.Count) 'Another build or servicing tool is active.'
}
try {
    Require ($PSVersionTable.PSVersion -ge [version]'7.5') 'PowerShell 7.5+ required.'
    $r.ScriptSHA256=(Get-FileHash -LiteralPath $PSCommandPath).Hash
    $r.Admin=([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if(!$r.Admin){$r.Problems+='An elevated local terminal is required.'}
    CheckIdle
    CheckFile $stage '72E4BA7547B8CF7D4A9F227A88BC0E4749534C793F4C819A7D5F6CBB3C4D3B2A'
    $s=Get-Content -LiteralPath $stage -Raw | ConvertFrom-Json
    Require ($s.Root -eq $root -and $s.Files.Count -eq 99) 'Wrong staging record.'
    foreach($row in $s.Files){CheckFile (Join-Path $root $row.Rel) $row.SHA}
    $r.Inputs=$s.Files.Count
    CheckFile $cache '34639E75C32DEAC5B25F3320E6E6F2E0A1DD0D0C1929F406F76DAC4FA8221DA4'
    CheckFile $apps '76818475C0FE6A56E78E1F6032E9001BEC9F1EADC98F094AFE3CA2CC78FC5268'
    $c=Get-Content -LiteralPath $cache -Raw | ConvertFrom-Json
    foreach($item in @($c.sourceFiles)+@($c.converterFiles)){
        $f=Get-Item -LiteralPath $item.sourcePath
        Require ($f.Length -eq $item.bytes -and !($f.Attributes -band [IO.FileAttributes]::ReparsePoint)) "Cache file mismatch $($item.name)"
    }
    $r.Payloads=$c.sourceFiles.Count
    $r.Tools=$c.converterFiles.Count
    $r.FreeBytes=(Get-PSDrive C).Free
    $r.Mounted=if($r.Admin){@(Get-WindowsImage -Mounted).Count}else{-1}
    if($r.Mounted -gt 0){$r.Problems+='Check mounted images before Build.'}
    $winPS="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $policy=& $winPS -NoProfile -NonInteractive -Command 'Import-Module Microsoft.PowerShell.Security -RequiredVersion 3.0.0.0 -ErrorAction Stop; Get-ExecutionPolicy -ErrorAction Stop'
    Require ($LASTEXITCODE -eq 0 -and @($policy).Count -eq 1) 'Windows PowerShell policy unknown.'
    $r.WindowsPowerShell=([string]$policy).Trim()
    if($r.WindowsPowerShell -notin @('RemoteSigned','Unrestricted','Bypass')){
        $r.Problems+="Windows PowerShell policy $($r.WindowsPowerShell). RC5 calls BlueLite_ResolveUUP.ps1 before cache seeding. Use an authorized local servicing environment."
    }
    Require (!$r.Problems.Count) 'Preflight stopped before Build.'
    if(!$Build){$r.State='CHECK_ONLY';$exitCode=0}
    else {
        CheckIdle
        $id | Out-File -LiteralPath $claim -NoClobber -Encoding ascii
        $r.Started=$true
        Push-Location -LiteralPath $root
        try {
            & "$root\PRE_MAX.cmd" --build $cache $apps
            $r.ChildExit=$LASTEXITCODE
        } finally {Pop-Location}
        Require ($r.ChildExit -eq 0) "RC5 exit $($r.ChildExit). Preserve all logs."
        $runs=@(Get-ChildItem -LiteralPath $logs -Directory | Where-Object Name -ne '20261217T153555Z_43246e5b')
        Require ($runs.Count -eq 1) 'Expected one new run.'
        $run=Get-Content -LiteralPath (Join-Path $runs[0].FullName 'Run.json') -Raw | ConvertFrom-Json
        Require ($run.RunId -eq $runs[0].Name -and $run.Mode -eq 'Build' -and $run.ChildExit -eq 0 -and $run.Root -eq $root) 'Run identity mismatch.'
        $reports=@(Get-ChildItem -LiteralPath $runs[0].FullName -File -Filter '*SourceBuildPlan_Report.json')
        Require ($reports.Count -eq 1) 'Missing or ambiguous native report.'
        $p=Get-Content -LiteralPath $reports[0].FullName -Raw | ConvertFrom-Json
        Require ($p.Mode -eq 'Build' -and $p.Status -eq 'ORIGINAL_VENDOR_NATIVE_IMAGE_BUILT_NOT_RELEASE_CERTIFIED' -and $p.NativeImageEngineExit -eq 0) 'Missing native success.'
        Require ($p.Build -eq '26300.10248' -and $p.UUID -eq 'ece31378-7abf-486e-8e0a-22629c1b9982' -and $p.SelectedVendorZipSHA256 -eq $c.sourceZipSHA) 'Wrong source.'
        Require ($p.Stage -match '^C:\\work\\_UUP\\B54\\BlueLite_Work\\S[0-9a-f]{8}$' -and $p.Stage -ne "$root\BlueLite_Work\S7dbc6c41") 'Unexpected stage.'
        $r.Stage=$p.Stage
        $r.Report=$reports[0].FullName
        $r.ReportSHA256=(Get-FileHash -LiteralPath $r.Report).Hash
        $iso=@(Get-ChildItem -LiteralPath $p.Stage -File -Filter '*.iso')
        Require ($iso.Count -eq 1) 'Expected one ISO.'
        CheckFile $iso[0].FullName $p.NativeISO_SHA256
        CheckFile "$($p.Stage)\ISOFOLDER\sources\install.wim" $p.NativeInstallWIM_SHA256
        $r.Evidence=Join-Path $logs ("PRE_MAX_Evidence_"+$run.RunId+".zip")
        Require (!(Test-Path -LiteralPath (Join-Path $logs ("Evidence_HOLD_"+$run.RunId+".json")))) 'Native evidence mirror HOLD.'
        $r.EvidenceSHA256=(Get-FileHash -LiteralPath $r.Evidence).Hash
        $r.State='BUILT_PENDING_INDEPENDENT_QA'
        $exitCode=0
    }
} catch {
    $r.Problems+=$_.Exception.Message
    if($null -ne $r.ChildExit -and $r.ChildExit -ne 0){$exitCode=$r.ChildExit}
} finally {
    $r.EndUTC=[datetime]::UtcNow.ToString('o')
    $receipt=Join-Path $journal ("Local_"+$id+".json")
    $r|ConvertTo-Json -Depth 6|Out-File -LiteralPath $receipt -NoClobber -Encoding utf8
    Write-Host $r.State $receipt
    foreach($problem in $r.Problems){Write-Host $problem}
}
exit $exitCode
