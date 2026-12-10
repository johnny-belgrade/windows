# Source transformer ONLY. Generated final hook is guarded against execution.
[CmdletBinding()]param([Parameter(Mandatory)][string]$InputPath,[Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if((Get-FileHash -LiteralPath $InputPath).Hash -cne 'FDA37B11C2EABA63377120206584E990BDAD29FD6D251D14B330CCBD25FD95E6'){throw 'F42_INPUT'}
if([IO.Path]::GetFullPath($OutputPath) -cne $OutputPath -or (Split-Path $OutputPath -Parent) -cne 'C:\work\_UUP\temp\R055_OP42\Draft' -or (Test-Path -LiteralPath $OutputPath)){throw 'F42_OUTPUT'}
$a=[IO.File]::ReadAllLines($InputPath)
if($a.Length -ne 617 -or $a[19] -cne ')' -or $a[254] -notmatch 'R054: own short mount' -or $a[273] -notmatch 'New-Item -ItemType Directory -Path \$mountDir' -or $a[306] -notmatch 'Mount final install.wim' -or $a[312] -cne '    $mounted=$true' -or $a[528] -notmatch 'Commit and unmount final WIM' -or $a[600] -notmatch 'Remove-Item -LiteralPath \$WorkDirectory' -or $a[611] -notmatch 'if \(\$mounted'){throw 'F42_ANCHOR'}
$lines=[Collections.Generic.List[string]]::new()
$lines.AddRange([string[]]$a)
function ReplaceRange([int]$first,[int]$last,[string[]]$replacement){
 $lines.RemoveRange($first-1,$last-$first+1)
 $lines.InsertRange($first-1,$replacement)
}
ReplaceRange 612 615 @(
 '    # Failure preserves evidence; no automatic discard from a stale flag.'
 '    if ($mounted -and $mountDir) {'
 '        Write-Warning "OP42 HOLD: preserve native state; independent ownership and hive release proof required."'
 '        try { $null=Save-BL42FinalSnapshot ''Failure'' ''Mounted'' } catch { Write-Warning $_.Exception.Message }'
 '    }'
)
ReplaceRange 601 601 @(
 '    $null=Save-BL42FinalSnapshot ''Promoted'' ''Released'''
 '    # Retain promotion backup and exact evidence for separate disposal.'
)
ReplaceRange 532 532 @('    if (Test-Path -LiteralPath $exportWim) { throw ''OP42_EXPORT_ALREADY_EXISTS'' }')
ReplaceRange 529 530 @(
 '    $null=Save-BL42FinalSnapshot ''PreCommit'' ''Mounted'''
 '    Invoke-Dism @(''/Unmount-Image'',"/MountDir:$mountDir",''/Commit'') ''Commit and unmount final WIM'''
 '    $null=Save-BL42FinalSnapshot ''Released'' ''Released'''
 '    $mounted=$false'
)
ReplaceRange 313 313 @('    # Mounted state was recorded before WinRE checks.')
ReplaceRange 306 307 @(
 '    $baselineWimIdentity=Read-BlueLiteWimIdentity $WimPath'
 '    $baseline=Save-BL42FinalSnapshot ''Baseline'' ''Baseline'''
 '    if($baseline.ImageSHA -cne $BL42Transition.Observation.ImageSHA){throw ''OP42_FINAL_INPUT_SHA''}'
 '    Invoke-Dism @(''/Mount-Image'',"/ImageFile:$WimPath","/Index:$Index","/MountDir:$mountDir") ''Mount final install.wim'''
 '    $mounted=$true'
 '    $null=Save-BL42FinalSnapshot ''Mounted'' ''Mounted'''
)
ReplaceRange 255 274 @(
 '    # Exact fresh final scope; no reuse of previous workspace.'
 '    $BL42Root=[IO.Path]::GetFullPath((Get-Location).Path)'
 '    if($BL42Root.Length -gt 96 -or $BL42Root -notmatch ''^C:\\work\\[A-Za-z0-9_.\\-]+$''){throw ''OP42_FINAL_ROOT''}'
 '    if($WimPath -cne (Join-Path $BL42Root ''ISOFOLDER\sources\install.wim'')){throw ''OP42_FINAL_WIM''}'
 '    $WorkDirectory=Join-Path $BL42Root ''F'''
 '    $mountDir=Join-Path $WorkDirectory ''M'''
 '    $exportWim=Join-Path $WorkDirectory ''install.compact.wim'''
 '    if(Test-Path -LiteralPath $WorkDirectory){throw ''OP42_FINAL_WORK_EXISTS''}'
 '    $BL42LogRoot=Join-Path $BL42Root ''BlueLite_Logs'''
 '    . (Join-Path $PSScriptRoot ''BlueLite_OP42_NativeObservation_v1.ps1'')'
 '    function Read-BL42Pinned([string]$Path,[string]$SHA){'
 '        if($SHA -cnotmatch ''^[A-F0-9]{64}$'' -or $SHA -eq (''0''*64)){throw ''OP42_PIN''}'
 '        $item=Get-Item -LiteralPath $Path -Force'
 '        for($n=$item;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw ''OP42_REPARSE''}}'
 '        if((Get-FileHash -LiteralPath $Path).Hash -cne $SHA){throw ''OP42_PIN''}'
 '        Get-Content -LiteralPath $Path -Raw|ConvertFrom-Json'
 '    }'
 '    $BL42Parent=Read-BL42Pinned (Join-Path $BL42LogRoot ''OP38.Parent.json'') $env:BL38_PARENT_SHA'
 '    $BL42Sorted=Read-BL42Pinned (Join-Path $BL42LogRoot ''OP38.Sorted.json'') $env:BL38_SORTED_SHA'
 '    $BL42Transition=Read-BL42Pinned (Join-Path $BL42LogRoot ''OP42.InstallReleased.json'') $env:BL42_INSTALL_RELEASE_SHA'
 '    $BL42Producer=Read-BL42Pinned (Join-Path $BL42LogRoot ''OP42.ExportAfter.json'') $BL42Transition.ExportSHA'
 '    if($BL42Parent.Schema -cne ''BlueLite.OP38.Parent.v1'' -or $BL42Sorted.Schema -cne ''BlueLite.OP38.Sorted.v1'' -or $BL42Producer.Schema -cne ''BlueLite.OP42.ExportAfter.v1'' -or $BL42Transition.Schema -cne ''BlueLite.OP42.InstallReleased.v1''){throw ''OP42_FINAL_SCHEMA''}'
 '    if($BL42Parent.Root -cne $BL42Root -or $BL42Sorted.ParentSHA -cne $env:BL38_PARENT_SHA -or $BL42Sorted.Source.Root -cne $BL42Root -or $BL42Sorted.Source.RunId -cne $BL42Parent.RunId -or $BL42Sorted.Source.Nonce -cne $BL42Parent.Nonce){throw ''OP42_FINAL_SOURCE''}'
 '    foreach($ctx in @($BL42Transition.Context,$BL42Producer.Context)){'
 '        if($ctx.Root -cne $BL42Root -or $ctx.RunId -cne $BL42Parent.RunId -or $ctx.Nonce -cne $BL42Parent.Nonce -or $ctx.ParentSHA -cne $env:BL38_PARENT_SHA -or $ctx.SortedSHA -cne $env:BL38_SORTED_SHA -or $ctx.Image -cne $WimPath){throw ''OP42_FINAL_CONTEXT''}'
 '    }'
 '    if($BL42Transition.NativeExit -ne 0 -or $BL42Transition.UnresolvedFailure -ne $false -or $BL42Transition.Observation.State -cne ''Released'' -or $BL42Transition.Observation.TargetCount -ne 0 -or $BL42Transition.Observation.Image -cne $WimPath -or $BL42Transition.Observation.Index -ne $Index){throw ''OP42_FINAL_TRANSITION''}'
 '    if($BL42Parent.RunId -cnotmatch ''^[a-f0-9]{32}$''){throw ''OP42_FINAL_RUNID''}'
 '    $BL42Attempt=[guid]::NewGuid().ToString(''N'')'
 '    $BL42SoftName="BL42_$($BL42Parent.RunId)_$($BL42Attempt)_SOFTWARE"'
 '    $BL42SysName="BL42_$($BL42Parent.RunId)_$($BL42Attempt)_SYSTEM"'
 '    foreach($n in @($BL42SoftName,$BL42SysName)){if(Test-Path -LiteralPath ("Registry::HKEY_LOCAL_MACHINE\"+$n)){throw ''OP42_HIVE_EXISTS''}}'
 '    function Save-BL42FinalSnapshot([string]$Phase,[string]$State){'
 '        $obs=Get-BL42NativeObservation -Root $BL42Root -Kind Final -Index $Index -State $State -LogPath (Join-Path $BL42LogRoot ("OP42.Final.$Phase.DISM.log"))'
 '        $record=[pscustomobject]@{Schema=''BlueLite.OP42.FinalObservation.v1'';Phase=$Phase;Attempt=$BL42Attempt;RunId=$BL42Parent.RunId;Nonce=$BL42Parent.Nonce;ParentSHA=$env:BL38_PARENT_SHA;SortedSHA=$env:BL38_SORTED_SHA;InstallReleaseSHA=$env:BL42_INSTALL_RELEASE_SHA;Observation=$obs;RuntimeAuthority=$false}'
 '        $null=Save-BL42Observation $record (Join-Path $BL42LogRoot ("OP42.Final.$Phase.json"))'
 '        $obs'
 '    }'
 '    New-Item -ItemType Directory -Path $WorkDirectory -ErrorAction Stop|Out-Null'
 '    New-Item -ItemType Directory -Path $mountDir -ErrorAction Stop|Out-Null'
)
$script:raw=$lines -join [Environment]::NewLine
$nl=[Environment]::NewLine
function One([string]$old,[string]$new){
 if([regex]::Matches($script:raw,[regex]::Escape($old)).Count -ne 1){throw "F42_REPLACE $old"}
 $script:raw=$script:raw.Replace($old,$new)
}
One '    & reg.exe @RegArgs | Out-Null' (@(
 '    $RegArgs=@($RegArgs|ForEach-Object{Convert-BL42HiveAlias $_})'
 '    & reg.exe @RegArgs | Out-Null'
) -join $nl)
One '    $out=@(& reg.exe query $Key /v $Name 2>&1 | ForEach-Object { $_.ToString() })' (@(
 '    $Key=Convert-BL42HiveAlias $Key'
 '    $out=@(& reg.exe query $Key /v $Name 2>&1 | ForEach-Object { $_.ToString() })'
) -join $nl)
One 'function Invoke-Reg([string[]]$RegArgs,[string]$Label,[switch]$AllowMissing) {' (@(
 'function Convert-BL42HiveAlias([string]$Value){'
 '    foreach($pair in @(@(''HKLM\BlueLiteSOFTWARE'',$BL42SoftName),@(''HKLM\BlueLiteSYSTEM'',$BL42SysName))){'
 '        if($Value -ieq $pair[0] -or $Value.StartsWith($pair[0]+''\'',[StringComparison]::OrdinalIgnoreCase)){'
 '            return (''HKLM\''+$pair[1]+$Value.Substring($pair[0].Length))'
 '        }'
 '    }'
 '    $Value'
 '}'
 'function Invoke-Reg([string[]]$RegArgs,[string]$Label,[switch]$AllowMissing) {'
) -join $nl)
$head=$script:raw.IndexOf(')'+$nl+$nl+'$ErrorActionPreference = ''Stop''',[StringComparison]::Ordinal)
if($head -lt 0){throw 'F42_GUARD_ANCHOR'}
$script:raw=$script:raw.Insert($head+1+$nl.Length,('throw ''OP42_SOURCE_DRAFT_DO_NOT_EXECUTE'''+$nl))
$b=[Text.UTF8Encoding]::new($false).GetBytes($script:raw+$nl)
$f=[IO.File]::Open($OutputPath,[IO.FileMode]::CreateNew)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='GUARDED_FINAL_HOOK_SOURCE_ONLY';Output=$OutputPath;SHA=(Get-FileHash -LiteralPath $OutputPath).Hash;Bytes=$b.Length;RunAllowed=$false}
