# Windows PowerShell 5.1, offline image only. No host security modifications.
[CmdletBinding()]param(
 [Parameter(Mandatory)][ValidateSet('Pre','Post')][string]$Mode,
 [Parameter(Mandatory)][string]$Root,
 [Parameter(Mandatory)][string]$Image,
 [Parameter(Mandatory)][int]$Index,
 [Parameter(Mandatory)][string]$Target,
 [Parameter(Mandatory)][string]$ParentSHA,
 [Parameter(Mandatory)][string]$SortedSHA,
 [Parameter(Mandatory)][string]$Attempt
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$env:PSModulePath="$env:SystemRoot\System32\WindowsPowerShell\v1.0\Modules"
function Digest([string]$p){
 $s=[IO.File]::OpenRead($p);$a=[Security.Cryptography.SHA256]::Create()
 try{[BitConverter]::ToString($a.ComputeHash($s)).Replace('-','')}finally{$s.Dispose();$a.Dispose()}
}
function Assert-File([string]$p,[string]$h){
 if($h -cnotmatch '^[A-F0-9]{64}$' -or !(Test-Path -LiteralPath $p -PathType Leaf) -or (Digest $p) -cne $h){throw 'N38_PIN'}
 for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'N38_REPARSE'}}
}
function Save-New([string]$p,$v){
 $b=[Text.UTF8Encoding]::new($false).GetBytes(($v|ConvertTo-Json -Depth 12))
 $f=[IO.File]::Open($p,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
}
$rc=73
try{
 $r=[IO.Path]::GetFullPath($Root).TrimEnd([char]92)
 if($r -cne $Root -or $r.Length -gt 96 -or $r -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$' -or $Index -ne 1 -or $Attempt -notmatch '^\d{1,5}_\d{1,5}$'){throw 'N38_SCOPE'}
 $m=[IO.Path]::GetFullPath($Target).TrimEnd([char]92)
 $i=[IO.Path]::GetFullPath((Join-Path $r $Image))
 if([IO.Path]::IsPathRooted($Image)){$i=[IO.Path]::GetFullPath($Image)}
 if($m -ine (Join-Path $r 'M') -or $i -ine (Join-Path $r 'ISOFOLDER\sources\install.wim')){throw 'N38_TARGET'}
 foreach($p in @($m,$i)){
  for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'N38_REPARSE'}}
 }
 $l=Join-Path $r 'BlueLite_Logs'
 $pp=Join-Path $l 'OP38.Parent.json';$sp=Join-Path $l 'OP38.Sorted.json'
 Assert-File $pp $ParentSHA;Assert-File $sp $SortedSHA
 $parent=Get-Content -LiteralPath $pp -Raw|ConvertFrom-Json
 $sorted=Get-Content -LiteralPath $sp -Raw|ConvertFrom-Json
 $source=$sorted.Source
 if($parent.Schema -cne 'BlueLite.OP38.Parent.v1' -or $sorted.Schema -cne 'BlueLite.OP38.Sorted.v1' -or $sorted.ParentSHA -cne $ParentSHA -or $parent.Root -cne $r -or $source.Root -cne $r -or $source.RunId -cne $parent.RunId -or $source.Nonce -cne $parent.Nonce -or $source.UUID -cne $parent.UUID -or $source.Build -cne $parent.Build){throw 'N38_PARENT'}
 Import-Module Dism -ErrorAction Stop
 $pre=Join-Path $l ("OP38.Pre.$Attempt.json")
 $post=Join-Path $l ("OP38.Post.$Attempt.json")
 function Get-Targets {
  @(Get-WindowsImage -Mounted -LogPath (Join-Path $l "OP38.Native.$Attempt.log") -ErrorAction Stop | Where-Object{[string]$_.Path -ieq $m -or [string]$_.ImagePath -ieq $i})
 }
 function Assert-Owned{
  $hits=@(Get-Targets)
  if($hits.Count -ne 1){throw 'N38_OWN_COUNT'}
  $h=$hits[0]
  if([string]$h.Path -ine $m -or [string]$h.ImagePath -ine $i -or [int]$h.ImageIndex -ne $Index -or [string]$h.MountStatus -ine 'Ok' -or [string]$h.MountMode -ine 'ReadWrite'){throw 'N38_OWN_STATE'}
 }
 if($Mode -eq 'Pre'){
  if(@(Get-Targets).Count -or @(Get-ChildItem -LiteralPath $m -Force).Count){throw 'N38_PREEXISTING'}
  $w=@(Get-WindowsImage -ImagePath $i -ErrorAction Stop)
  if($w.Count -ne 1 -or [int]$w[0].ImageIndex -ne $Index){throw 'N38_WIM_INDEX'}
  $wi=Get-WindowsImage -ImagePath $i -Index $Index -ErrorAction Stop
  if($wi.EditionId -ine 'Professional' -or [int]$wi.Architecture -ne 9){throw 'N38_WIM_PROFILE'}
  Save-New $pre ([ordered]@{Schema='BlueLite.OP38.Pre.v1';Root=$r;RunId=$parent.RunId;Nonce=$parent.Nonce;ParentSHA=$ParentSHA;SortedSHA=$SortedSHA;Image=$i;Index=$Index;Target=$m;ImageSHA=(Digest $i);ImageBytes=(Get-Item -LiteralPath $i).Length;UTC=[datetime]::UtcNow.ToString('o');PriorTargetCount=0})
  # Return the pre-receipt hash to the CMD parent via a new fixed-format pin file.
  $f=[IO.File]::Open((Join-Path $l "OP38.Pre.$Attempt.sha256"),[IO.FileMode]::CreateNew)
  try{$b=[Text.Encoding]::ASCII.GetBytes((Digest $pre));$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
  exit 0
 }
 # No discard attempt without exact current-run pre-receipt, fresh observation and owned WIM.
 $preSHA=$env:BL38_PRE_SHA
 Assert-File $pre $preSHA
 $b=Get-Content -LiteralPath $pre -Raw|ConvertFrom-Json
 if($b.Schema -cne 'BlueLite.OP38.Pre.v1' -or $b.Root -cne $r -or $b.RunId -cne $parent.RunId -or $b.Nonce -cne $parent.Nonce -or $b.ParentSHA -cne $ParentSHA -or $b.SortedSHA -cne $SortedSHA -or $b.Image -ine $i -or $b.Target -ine $m -or $b.Index -ne $Index -or $b.PriorTargetCount -ne 0){throw 'N38_PRE_BINDING'}
 $t=[datetime]::Parse($b.UTC).ToUniversalTime()
 if($t -gt [datetime]::UtcNow -or ([datetime]::UtcNow-$t).TotalHours -gt 6){throw 'N38_PRE_TIME'}
 Assert-Owned
 $rc=71
 try{
  $inv=@(Get-AppxProvisionedPackage -Path $m -LogPath (Join-Path $l "OP38.Inventory.$Attempt.log") -ErrorAction Stop)
  Assert-Owned
  . (Join-Path $PSScriptRoot 'BlueLite_AppxStageGate_R055_OP34_v2.ps1')
  $v=Assert-BLStageAppxInventory $source.Plan $inv
  Save-New $post ([ordered]@{Status='PASS_EXACT_EARLY_APPX';ParentSHA=$ParentSHA;SortedSHA=$SortedSHA;PreSHA=$preSHA;RunId=$parent.RunId;Index=$Index;UTC=[datetime]::UtcNow.ToString('o');Inventory=$v})
  exit 0
 }catch{
  # Preserve the inventory error; discard only a currently and exactly observed run-owned offline target.
  $why=$_.Exception.Message
  $rc=73
  Assert-Owned
  $rc=72
  Dismount-WindowsImage -Path $m -Discard -LogPath (Join-Path $l "OP38.Discard.$Attempt.log") -ErrorAction Stop|Out-Null
  if(@(Get-Targets).Count){throw 'N38_DISCARD_NOT_CONFIRMED'}
  Save-New $post ([ordered]@{Status='HOLD_APPX_DISCARD_CONFIRMED';ParentSHA=$ParentSHA;SortedSHA=$SortedSHA;PreSHA=$preSHA;RunId=$parent.RunId;Index=$Index;UTC=[datetime]::UtcNow.ToString('o');Error=$why})
  exit 71
 }
}catch{[Console]::Error.WriteLine($_.Exception.Message);exit $rc}
