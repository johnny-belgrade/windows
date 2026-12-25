#requires -Version 7.5
[CmdletBinding(DefaultParameterSetName='Check')]
param(
 [Parameter(Mandatory,ParameterSetName='Run')][switch]$Build,
 [Parameter(Mandatory,ParameterSetName='QA')][ValidatePattern('^[A-F0-9]{64}$')][string]$Verify
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root='C:\work\_UUP\B571'
$cmd="$root\PRE_MAX.cmd"
$logs="$root\BlueLite_Logs"
$j='C:\work\logs\R055_20261121\OP58_20261225'
$cache='C:\work\_UUP\B52\SourceCache.json'
$apps='C:\work\_UUP\B52\OfficialApps.aria2'
$stageList='C:\work\logs\R055_20261121\OP57_20261225\Stage61.json'
$ps7='C:\Program Files\PowerShell\7\pwsh.exe'
$old='20261225T122242Z_b75aeda7'
$claim="$j\B571.claim"
$console="$j\B571_Console.log"
$receipt="$j\B571_Exit.json"
$qa="$j\B571_QA.json"
function Need([bool]$ok,[string]$why){if(!$ok){throw "HOLD $why"}}
function Hash([string]$f){(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash}
function Save([string]$p,$o){
 $bytes=[Text.Encoding]::UTF8.GetBytes(($o|ConvertTo-Json -Depth 6))
 $handle=[IO.File]::Open($p,'CreateNew','Write','None')
 try{$handle.Write($bytes);$handle.Flush($true)}finally{$handle.Dispose()}
 Hash $p
}
function Plain([string]$p){
 for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){
  Need (!(($n.Attributes -band [IO.FileAttributes]::ReparsePoint))) "LINK $p"
 }
}
Need ($IsWindows -and [Environment]::Is64BitProcess -and [Environment]::ProcessPath -eq $ps7 -and (Hash $ps7) -eq '1D95A10B09D3D2DE2AFBD95B2094A7DE1C4C7196381B73C4A47CB3338109861D') 'RUNTIME'
foreach($d in @($j,$root,$logs,$cache,$apps,$stageList)){Plain $d}
$me=Hash $PSCommandPath
if($PSCmdlet.ParameterSetName -eq 'QA'){
 $q=[ordered]@{PID=$PID;UTC=[datetime]::UtcNow;Receipt=$Verify;Outcome='HOLD';Next='Preserve evidence and review'}
 $result=17
 try{
  Need ((Hash $receipt) -eq $Verify) 'EXIT_PIN'
  $r=Get-Content -LiteralPath $receipt -Raw|ConvertFrom-Json
  Need ($r.PID -ne $PID -and $r.Script -eq $me -and $r.Claim -eq (Hash $claim) -and $r.Console -eq (Hash $console) -and $r.Seconds -gt 0) 'PROVENANCE'
  $q.BuildSeconds=$r.Seconds
  $q.ExitCode=$r.ExitCode
  $q.Mounts=@(Get-WindowsImage -Mounted).Count
  Need ($r.ExitCode -eq 0 -and $q.Mounts -eq 0) 'NATIVE_EXIT_OR_MOUNT'
  $dirs=@(Get-ChildItem $logs -Directory|Where-Object Name -ne $old)
  Need ($dirs.Count -eq 1 -and $dirs[0].Name -match '^\d{8}T\d{6}Z_[0-9a-f]{8}$') 'RUN_ID'
  $dir=$dirs[0].FullName
  $id=$dirs[0].Name
  $info=Get-Content "$dir\Run.json" -Raw|ConvertFrom-Json
  Need ($info.Mode -eq 'Build' -and $info.Root -eq $root -and $info.RunId -eq $id -and $info.ChildExit -eq 0) 'RUN'
  $reports=@(Get-ChildItem $dir -File -Filter '*_SourceBuildPlan_Report.json')
  Need ($reports.Count -eq 1) 'REPORT_COUNT'
  $p=Get-Content -LiteralPath $reports[0].FullName -Raw|ConvertFrom-Json
  $q.Controller=Hash $reports[0].FullName
  Need ($p.Mode -eq 'Build' -and $p.Status -eq 'ORIGINAL_VENDOR_NATIVE_IMAGE_BUILT_NOT_RELEASE_CERTIFIED' -and $p.NativeImageEngineExit -eq 0 -and $p.Build -eq '26300.10248' -and $p.UUID -eq 'ece31378-7abf-486e-8e0a-22629c1b9982' -and $p.CacheManifestSHA256 -eq (Hash $cache) -and $p.SelectedVendorZipSHA256 -eq 'D1DD29C8DF7DE82D6B5C2B94249E72ED32D8A222C77434212D414E1F4C99A46C') 'CONTROLLER'
  $s=$p.Stage
  Need ((Split-Path $s -Parent) -eq "$root\BlueLite_Work" -and (Split-Path $s -Leaf) -match '^S[0-9a-f]{8}$' -and (Split-Path $s -Leaf) -ne 'S2c15b919') 'STAGE'
  Plain $s
  $q.Stage=$s
  $iso=@(Get-ChildItem $s -File -Filter '*.iso')
  Need ($iso.Count -eq 1) 'ISO_COUNT'
  $q.Files=foreach($path in @("$s\ISOFOLDER\sources\install.wim","$s\ISOFOLDER\sources\boot.wim",$iso[0].FullName)){
   Plain $path
   $f=Get-Item -LiteralPath $path
   [ordered]@{Path=$path;Bytes=$f.Length;SHA256=Hash $path}
  }
  Need ($q.Files[0].Bytes -eq $p.NativeInstallWIM_Bytes -and $q.Files[0].SHA256 -eq $p.NativeInstallWIM_SHA256 -and $q.Files[2].Bytes -eq $p.NativeISO_Bytes -and $q.Files[2].SHA256 -eq $p.NativeISO_SHA256) 'MEDIA'
  $q.RawIsoDeltaBytes=$q.Files[2].Bytes-5500000000L
  $zip="PRE_MAX_Evidence_$id.zip"
  $q.Evidence=Hash "$logs\$zip"
  Need ($q.Evidence -eq (Hash "C:\work\_UUP\UUP-history\B571\BlueLite_Logs\$zip")) 'MIRROR'
  $q.Outcome='RAW_ARTIFACT_HASH_PASS'
  $q.Next='Independent component and boot review required'
  $result=0
 }catch{$q.Error=$_.Exception.Message}
 $h=Save $qa $q
 Write-Host "$($q.Outcome) $qa $h"
 exit $result
}
Need ([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) 'ADMIN'
Need ((Hash $stageList) -eq '492F8657BF4F18D4945EE6ADC92E2C487F538516A7490B1D96AECE9C4C77E4AD' -and (Hash $cache) -eq '34639E75C32DEAC5B25F3320E6E6F2E0A1DD0D0C1929F406F76DAC4FA8221DA4' -and (Hash $apps) -eq '76818475C0FE6A56E78E1F6032E9001BEC9F1EADC98F094AFE3CA2CC78FC5268') 'INPUT'
$a=Get-Content $stageList -Raw|ConvertFrom-Json
Need ($a.Root -eq $root -and $a.Files.Count -eq 97) 'ROOT'
foreach($i in $a.Files){$path=Join-Path $root $i.Rel;Plain $path;Need ((Hash $path) -eq $i.SHA) $i.Rel}
$c=Get-Content $cache -Raw|ConvertFrom-Json
Need ($c.sourceFiles.Count -eq 129 -and $c.converterFiles.Count -eq 2) 'COUNT'
foreach($i in @($c.sourceFiles)+@($c.converterFiles)){Need ((Get-Item -LiteralPath $i.sourcePath).Length -eq $i.bytes) $i.name}
foreach($f in @($claim,$receipt,$qa,$console)){Need (!(Test-Path -LiteralPath $f)) 'EXISTING_RUN'}
Need (@(Get-ChildItem $logs -Directory|Where-Object Name -ne $old).Count -eq 0 -and @(Get-ChildItem $logs -File -Filter 'PRE_MAX_Bootstrap_*').Count -eq 1) 'LATER_ACTIVITY'
Need (@(Get-WindowsImage -Mounted).Count -eq 0 -and @(Get-Process -Name dism,dismhost,aria2c,oscdimg,wimlib-imagex -ErrorAction SilentlyContinue).Count -eq 0) 'BUSY'
$free=(Get-PSDrive C).Free
Write-Host "INPUT_CHECK_OK B571 97+129+2 free=$free"
if(!$Build){exit 0}
$ch=Save $claim ([ordered]@{PID=$PID;UTC=[datetime]::UtcNow;Script=$me;Command=$cmd;Source=Hash $cache;Apps=Hash $apps;Next='One authorized Build'})
$start=[datetime]::UtcNow
$timer=[Diagnostics.Stopwatch]::StartNew()
$code=17
$errorText=''
try{
 & $cmd --build $cache $apps *> $console
 $code=$LASTEXITCODE
}catch{$errorText=$_.Exception.Message}
$timer.Stop()
$end=[datetime]::UtcNow
$logHash=if(Test-Path $console){Hash $console}else{''}
$h=Save $receipt ([ordered]@{PID=$PID;StartUTC=$start;EndUTC=$end;Seconds=$timer.Elapsed.TotalSeconds;Claim=$ch;Script=$me;ExitCode=$code;Error=$errorText;Console=$logHash;FreeBefore=$free;FreeAfter=(Get-PSDrive C).Free;Next='Fresh PS7 QA'})
Write-Host "NATIVE_EXIT=$code seconds=$($timer.Elapsed.TotalSeconds) $receipt $h"
& $ps7 -NoProfile -NonInteractive -File $PSCommandPath -Verify $h
exit $LASTEXITCODE
