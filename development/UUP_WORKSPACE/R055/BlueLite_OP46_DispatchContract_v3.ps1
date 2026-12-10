# Read-only pre-dispatch evidence; this module never starts a converter.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$Stage,
 [Parameter(Mandatory)][string]$ParentPath,
 [Parameter(Mandatory)][string]$ParentSHA256,
 [Parameter(Mandatory)][string]$ArchivePath,
 [Parameter(Mandatory)][string]$ArchiveSHA256,
 [Parameter(Mandatory)][string]$ExpectedUUID,
 [Parameter(Mandatory)][string]$ExpectedBuild,
 [Parameter(Mandatory)][string]$GuardedConverter,
 [Parameter(Mandatory)][string]$GuardedSHA256
)
$ErrorActionPreference='Stop'
function Assert45([bool]$Condition,[string]$Reason){if(!$Condition){throw "OP45_DISPATCH_HOLD: $Reason"}}
function Hash45([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash}
function NoLink45([string]$Path){
 $item=Get-Item -LiteralPath $Path -Force
 while($null -ne $item){
  Assert45 (!(($item.Attributes -band [IO.FileAttributes]::ReparsePoint))) "Reparse point: $($item.FullName)"
  if($item -is [IO.FileInfo]){$item=$item.Directory}else{$item=$item.Parent}
 }
}
$root=[IO.Path]::GetFullPath($Stage).TrimEnd('\')
Assert45 ($root -match '^C:\\work\\[A-Za-z0-9_.\\-]+$' -and $root.Length -le 96) 'Stage must be simple owned C:\work path <=96'
NoLink45 $root
Assert45 ([IO.Path]::GetFullPath($ParentPath) -ieq (Join-Path $root 'BlueLite_Logs\OP38.Parent.json')) 'Parent location'
NoLink45 $ParentPath
Assert45 ((Hash45 $ParentPath) -eq $ParentSHA256) 'Parent SHA'
$p=Get-Content -LiteralPath $ParentPath -Raw | ConvertFrom-Json
Assert45 ($p.Schema -eq 'BlueLite.OP38.Parent.v1' -and $p.RuntimeAuthority -eq $false) 'Parent schema/authority'
Assert45 ($p.Root -ieq $root) 'Parent root'
Assert45 ($p.RunId -match '^[0-9a-f]{32}$' -and $p.Nonce -match '^[0-9A-F]{32}$') 'Run identity'
Assert45 ($ExpectedBuild -match '^26300\.\d+$' -and $p.Build -eq $ExpectedBuild -and $p.UUID -eq $ExpectedUUID) 'Selected build/UUID'
$age=([DateTimeOffset]::UtcNow-[DateTimeOffset]::Parse([string]$p.UTC)).TotalMinutes
Assert45 ($age -ge -1 -and $age -le 30) 'Parent is not fresh (30-minute window)'
NoLink45 $ArchivePath
Assert45 ((Hash45 $ArchivePath) -eq $ArchiveSHA256 -and $p.ArchiveSHA -eq $ArchiveSHA256) 'Archive identity'
$raw=Join-Path $root 'UUPs'
Assert45 (Test-Path -LiteralPath $raw -PathType Container) 'Current raw payload missing'
NoLink45 $raw
$entries=@(Get-ChildItem -LiteralPath $raw -Force)
$marker=@($entries|Where-Object Name -ceq '.README')
Assert45 ($marker.Count -le 1) 'Vendor marker cardinality'
$markerSHA=$null
if($marker.Count){
 Assert45 ($marker[0] -is [IO.FileInfo] -and !(($marker[0].Attributes -band [IO.FileAttributes]::ReparsePoint)) -and $marker[0].Length -eq 134) 'Vendor marker type/length'
 $markerSHA=Hash45 $marker[0].FullName
 Assert45 ($markerSHA -ceq 'BC42527DEAE7F8D2E5645015CD1A6C11153DA791777D6CCBE9EF71B3AE86B244') 'Unknown vendor marker bytes'
}
$files=@($entries|Where-Object Name -cne '.README')
Assert45 ($files.Count -gt 0 -and $files.Count -eq @($p.Rows).Count) 'Current raw payload count'
Assert45 (@($files|Where-Object {$_ -isnot [IO.FileInfo] -or ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)}).Count -eq 0) 'Unexpected directory or link in payload'
$seen=@{}
foreach($row in $p.Rows){
 Assert45 ($row.Name -eq [IO.Path]::GetFileName([string]$row.Name) -and !$seen.ContainsKey($row.Name)) 'Unsafe/duplicate payload row'
 $seen[$row.Name]=$true
 $f=Get-Item -LiteralPath (Join-Path $raw $row.Name) -Force
 Assert45 ($f -is [IO.FileInfo] -and !(($f.Attributes -band [IO.FileAttributes]::ReparsePoint)) -and $f.Length -eq [long]$row.Bytes) "Payload presence/size: $($row.Name)"
}
foreach($n in @('M','S','F','H','L','temp','ISOFOLDER')){
 Assert45 (!(Test-Path -LiteralPath (Join-Path $root $n))) "Workspace already exists: $n"
}
$required=@('ResolvedUUP.json','OriginalUUP_ConvertConfig.ini','WindowsQueue.original.txt','AppsQueue.original.txt','AppsQueue.filtered.txt','SourceTriad.log.json','ResolveAppDependencies.log','ContentSHA1.log')
Assert45 (@($p.Pins).Count -eq $required.Count) 'Parent pin count'
$pinNames=@{}
foreach($pin in $p.Pins){
 Assert45 ([IO.Path]::IsPathFullyQualified($pin.Path)) 'Parent pin must be absolute'
 $full=[IO.Path]::GetFullPath($pin.Path)
 $leaf=[IO.Path]::GetFileName($full)
 Assert45 ($full -ieq (Join-Path $root ('BlueLite_Logs\'+$leaf)) -and $leaf -in $required -and !$pinNames.ContainsKey($leaf)) 'Unexpected/duplicate pin'
 $pinNames[$leaf]=$true
 NoLink45 $full
 Assert45 ((Hash45 $full) -eq $pin.SHA256) "Parent pin: $($pin.Path)"
}
$resolved=Get-Content -LiteralPath (Join-Path $root 'BlueLite_Logs\ResolvedUUP.json') -Raw|ConvertFrom-Json
Assert45 ($resolved.UUP_ID -eq $p.UUID -and $resolved.UUP_BUILD -eq $p.Build -and $resolved.UUP_ARCH -eq 'amd64' -and $resolved.UUP_PACK -eq 'en-us' -and $resolved.UUP_EDITION -eq 'professional') 'Resolved source identity/profile'
$meta=@($p.Rows|Where-Object Name -match '^(?:Professional_|MetadataESD_Professional_).+\.esd)
Assert45 ($meta.Count -eq 1) 'Single Professional metadata row'
Assert45 ((Hash45 (Join-Path $raw $meta[0].Name)) -eq $meta[0].SHA256) 'Metadata SHA'
Assert45 ([IO.Path]::GetFullPath($GuardedConverter) -ieq (Join-Path $root 'convert-UUP.OP46-cbs-v1.cmd')) 'Guarded preview must be in current stage'
NoLink45 $GuardedConverter
Assert45 ((Hash45 $GuardedConverter) -eq $GuardedSHA256) 'Guarded converter SHA'
$lines=[IO.File]::ReadAllLines($GuardedConverter)
Assert45 ($lines[4] -eq 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -and $lines[5] -eq 'exit /b 74') 'Expected guarded source'
[pscustomobject]@{Schema='BlueLite.OP46.DispatchEvidence.v1';Stage=$root;RunId=$p.RunId;Nonce=$p.Nonce;Build=$p.Build;UUID=$p.UUID;ParentSHA256=$ParentSHA256;ArchiveSHA256=$ArchiveSHA256;GuardedSHA256=$GuardedSHA256;Rows=$files.Count;VendorMarkerCount=$marker.Count;VendorMarkerSHA256=$markerSHA;MetadataSHA256=$meta[0].SHA256;SoftwareAlias="BL45_$($p.RunId)_SOFTWARE";ComponentsAlias="BL45_$($p.RunId)_COMPONENTS";NativeAliasCheck='NOT_RUN';NativeMountCheck='NOT_RUN';RunAllowed=$false;RuntimeAuthority=$false;Status='SOURCE_READINESS_ONLY'}
)
Assert45 ($meta.Count -eq 1) 'Single Professional metadata row'
Assert45 ((Hash45 (Join-Path $raw $meta[0].Name)) -eq $meta[0].SHA256) 'Metadata SHA'
Assert45 ([IO.Path]::GetFullPath($GuardedConverter) -ieq (Join-Path $root 'convert-UUP.OP45-runtime-v2.cmd')) 'Guarded preview must be in current stage'
NoLink45 $GuardedConverter
Assert45 ((Hash45 $GuardedConverter) -eq $GuardedSHA256) 'Guarded converter SHA'
$lines=[IO.File]::ReadAllLines($GuardedConverter)
Assert45 ($lines[4] -eq 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -and $lines[5] -eq 'exit /b 74') 'Expected guarded source'
[pscustomobject]@{Schema='BlueLite.OP45.DispatchEvidence.v1';Stage=$root;RunId=$p.RunId;Nonce=$p.Nonce;Build=$p.Build;UUID=$p.UUID;ParentSHA256=$ParentSHA256;ArchiveSHA256=$ArchiveSHA256;GuardedSHA256=$GuardedSHA256;Rows=$files.Count;MetadataSHA256=$meta[0].SHA256;SoftwareAlias="BL45_$($p.RunId)_SOFTWARE";ComponentsAlias="BL45_$($p.RunId)_COMPONENTS";NativeAliasCheck='NOT_RUN';NativeMountCheck='NOT_RUN';RunAllowed=$false;RuntimeAuthority=$false;Status='SOURCE_READINESS_ONLY'}
