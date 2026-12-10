# Read-only native receipt coordinator. Original converter performs native writes; this script never does.
[CmdletBinding()]param(
 [Parameter(Mandatory)][ValidateSet('PreRecoveryExport','RecoveryExported','PreMount','Opened','AppxChecked','PreCommit','Committed','PreRelease','Released','PreTransform','Transformed','Seal')][string]$Action,
 [Parameter(Mandatory)][ValidateSet('Install','Recovery')][string]$Kind,
 [Parameter(Mandatory)][string]$Root,[Parameter(Mandatory)][string]$Image,[Parameter(Mandatory)][string]$Target,
 [Parameter(Mandatory)][int]$Index,[Parameter(Mandatory)][ValidateRange(1,999999)][int]$Sequence,
 [Parameter(Mandatory)][string]$ExportSHA,[Parameter(Mandatory)][string]$PreviousSHA,
 [Parameter(Mandatory)][string]$ParentSHA,[Parameter(Mandatory)][string]$SortedSHA,
 [ValidateSet('None','Commit','Append','Discard','Optimize','Metadata','RecoverySplit')][string]$Operation='None'
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
try{
 if($PSVersionTable.PSEdition -cne 'Core' -or $PSVersionTable.PSVersion.Major -ne 7){throw 'C43_PS7'}
 . (Join-Path $PSScriptRoot 'BlueLite_OP43_TransitionContract_v2.ps1')
 . (Join-Path $PSScriptRoot 'BlueLite_OP43_NativeObservation_v2.ps1')
 . (Join-Path $PSScriptRoot 'BlueLite_AppxStageGate_R055_OP34_v2.ps1')
 if($Root -cne [IO.Path]::GetFullPath($Root).TrimEnd([char]92) -or $Root.Length -gt 96 -or $Root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$'){throw 'C43_ROOT'}
 $logs=Join-Path $Root 'BlueLite_Logs'
 $img=[IO.Path]::GetFullPath($Image,$Root)
 $tar=[IO.Path]::GetFullPath($Target,$Root)
 $expectedImage=if($Kind -ceq 'Install'){Join-Path $Root 'ISOFOLDER\sources\install.wim'}else{Join-Path $Root 'temp\winre.wim'}
 if($img -cne $expectedImage -or $tar -cne (Join-Path $Root 'M') -or $Index -ne 1){throw 'C43_TARGET'}
 function AssertPath([string]$p,[bool]$leaf=$true){
  if($p -cne [IO.Path]::GetFullPath($p) -or !($p -ceq $Root -or $p.StartsWith($Root+'\',[StringComparison]::OrdinalIgnoreCase))){throw 'C43_PATH'}
  $i=Get-Item -LiteralPath $p -Force
  if($leaf -and $i -isnot [IO.FileInfo]){throw 'C43_FILE'}
  for($n=$i;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'C43_REPARSE'}}
 }
 function ReadPin([string]$p,[string]$sha){
  Assert-BL43SHA $sha;AssertPath $p
  $bytes=[IO.File]::ReadAllBytes($p)
  if([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)) -cne $sha){throw 'C43_RECEIPT_PIN'}
  [Text.Encoding]::UTF8.GetString($bytes)|ConvertFrom-Json
 }
 function FileDigest([string]$p){AssertPath $p;(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
 function SaveNew([string]$p,[string]$s){
  AssertPath (Split-Path $p -Parent) $false
  $b=[Text.UTF8Encoding]::new($false).GetBytes($s)
  $f=[IO.File]::Open($p,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
  try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
  (Get-FileHash -LiteralPath $p).Hash
 }
 function EventPath([int]$n){Join-Path $logs ('OP43.Event.{0:D6}.json' -f $n)}
 function AssertContext($a,$b){
  foreach($name in @('Root','RunId','Nonce','UUID','Build','ParentSHA','SortedSHA','MetadataESD','MetadataSHA','ConverterSHA','ToolPath','ToolSHA','ParentPID','Image')){
   if($a.$name -cne $b.$name){throw "C43_CONTEXT_$name"}
  }
  if((Convert-BL43UTC $a.ParentStartUTC) -ne (Convert-BL43UTC $b.ParentStartUTC)){throw 'C43_PARENT_TIME'}
 }
 AssertPath $Root $false;AssertPath $logs $false
 $export=ReadPin (Join-Path $logs 'OP42.ExportAfter.json') $ExportSHA
 $before=ReadPin (Join-Path $logs 'OP42.ExportBefore.json') $export.BeforeSHA
 $parent=ReadPin (Join-Path $logs 'OP38.Parent.json') $ParentSHA
 $sorted=ReadPin (Join-Path $logs 'OP38.Sorted.json') $SortedSHA
 $ctx=$export.Context
 if($export.Schema -cne 'BlueLite.OP42.ExportAfter.v1' -or $before.Schema -cne 'BlueLite.OP42.ExportBefore.v1' -or !$before.OutputAbsent -or $before.TargetCount -ne 0 -or $export.RuntimeAuthority -ne $false -or $parent.Schema -cne 'BlueLite.OP38.Parent.v1' -or $sorted.Schema -cne 'BlueLite.OP38.Sorted.v1'){throw 'C43_SCHEMAS'}
 AssertContext $before.Context $ctx
 if($ctx.Root -cne $Root -or $ctx.ParentSHA -cne $ParentSHA -or $ctx.SortedSHA -cne $SortedSHA -or $ctx.RunId -cne $parent.RunId -or $ctx.Nonce -cne $parent.Nonce -or $ctx.Build -cne $parent.Build -or $ctx.UUID -cne $parent.UUID -or $sorted.ParentSHA -cne $ParentSHA -or $sorted.Source.Root -cne $Root -or $sorted.Source.RunId -cne $ctx.RunId -or $sorted.Source.Nonce -cne $ctx.Nonce -or $sorted.Source.Build -cne $ctx.Build -or $sorted.Source.UUID -cne $ctx.UUID){throw 'C43_SOURCE'}
 if($ctx.ToolPath -cne (Join-Path $Root 'bin\bin64\wimlib-imagex.exe') -or (FileDigest $ctx.ToolPath) -cne $ctx.ToolSHA -or (FileDigest (Join-Path $Root 'convert-UUP.cmd')) -cne $ctx.ConverterSHA){throw 'C43_TOOL_OR_CONVERTER'}
 $found=@(& where.exe wimlib-imagex.exe)
 if($LASTEXITCODE -ne 0 -or !$found.Count -or $found[0] -ine $ctx.ToolPath){throw 'C43_TOOL_RESOLUTION'}
 $ppid=[int](Get-CimInstance -ClassName Win32_Process -Filter "ProcessId=$PID").ParentProcessId
 $process=Get-Process -Id $ppid -ErrorAction Stop
 if($ppid -ne $ctx.ParentPID -or $process.ProcessName -ine 'cmd' -or ([datetimeoffset]$process.StartTime).ToUniversalTime() -ne (Convert-BL43UTC $ctx.ParentStartUTC)){throw 'C43_CALLER'}
 $initial=New-BL43State $ctx $export.Observation $ExportSHA
 if($Sequence -eq 1){
  if($PreviousSHA -cne $ExportSHA){throw 'C43_FIRST_PIN'}
  $state=$initial
 }else{
  $prior=ReadPin (EventPath ($Sequence-1)) $PreviousSHA
  if($prior.Schema -cne 'BlueLite.OP43.EventReceipt.v1' -or $prior.Sequence -ne ($Sequence-1) -or $prior.ExportSHA -cne $ExportSHA -or $prior.RuntimeAuthority -ne $false){throw 'C43_PREVIOUS'}
  AssertContext $prior.State.Context $ctx
  $state=$prior.State
 }
 $tag=('OP43.Event.{0:D6}' -f $Sequence)
 if((Test-Path -LiteralPath (EventPath $Sequence)) -or (Test-Path -LiteralPath (Join-Path $logs ($tag+'.sha256')))){throw 'C43_SEQUENCE_EXISTS'}
 $event=[ordered]@{Sequence=$Sequence;RunId=$ctx.RunId;Nonce=$ctx.Nonce;ExportSHA=$ExportSHA;ParentSHA=$ParentSHA;SortedSHA=$SortedSHA;UTC='';Action=$Action;Kind=$Kind;Attempt=$state.Attempt;Operation=$Operation;Observation=$null;NativeExit=0;Error='';OutputAbsent=$false;TargetCount=-1;AppxProof=$null;AuxSHA='';BootSHA='';BootIndices=0;BIOS=$false;UEFI=$false;Setup=$false}
 function Observe([string]$st,[string]$suffix='DISM'){
  Get-BL42NativeObservation -Root $Root -Kind $Kind -Index 1 -State $st -LogPath (Join-Path $logs ($tag+'.'+$suffix+'.log'))
 }
 if($Action -ceq 'PreRecoveryExport'){
  if($Kind -cne 'Recovery' -or (Test-Path -LiteralPath $img) -or (FileDigest $ctx.MetadataESD) -cne $ctx.MetadataSHA){throw 'C43_RECOVERY_SOURCE'}
  AssertPath (Split-Path $img -Parent) $false
  Import-Module Dism -ErrorAction Stop
  if((Get-Command Get-WindowsImage).CommandType -ne 'Cmdlet'){throw 'C43_NATIVE_MODULE'}
  $hits=@(Get-WindowsImage -Mounted -LogPath (Join-Path $logs ($tag+'.DISM.log'))|Where-Object{[string]$_.ImagePath -ieq $img -or ([string]$_.Path).TrimEnd([char]92) -ieq $tar})
  if($hits.Count){throw 'C43_RECOVERY_ACTIVE'}
  $event.OutputAbsent=$true;$event.TargetCount=0
 }elseif($Action -in 'PreMount','RecoveryExported'){
  $event.Observation=Observe 'Baseline'
  if($Action -ceq 'PreMount'){$event.Attempt=[guid]::NewGuid().ToString('N')}
 }elseif($Action -in 'Opened','AppxChecked','PreCommit','Committed','PreRelease'){
  $event.Observation=Observe 'Mounted'
  if($Action -ceq 'AppxChecked'){
   if($Kind -cne 'Install' -or (Get-Command Get-AppxProvisionedPackage).CommandType -ne 'Cmdlet'){throw 'C43_APPX_NATIVE'}
   $apps=@(Get-AppxProvisionedPackage -Path $tar -LogPath (Join-Path $logs ($tag+'.Appx.log')) -ErrorAction Stop)
   $event.AppxProof=Assert-BLStageAppxInventory $sorted.Source.Plan $apps
   $event.Observation=Observe 'Mounted' 'AppxAfterDISM'
  }
 }else{
  $event.Observation=Observe 'Released'
  if($Action -ceq 'Transformed' -and $Operation -ceq 'RecoverySplit'){
   $aux=Join-Path $Root 'temp\boot.wim';$event.AuxSHA=FileDigest $aux
   $rows=@(Get-WindowsImage -ImagePath $aux -LogPath (Join-Path $logs ($tag+'.AuxDISM.log')))
   if($rows.Count -ne 1 -or $rows[0].ImageIndex -ne 1){throw 'C43_RECOVERY_SPLIT'}
  }
  if($Action -ceq 'Seal'){
   if($Kind -cne 'Install'){throw 'C43_SEAL_KIND'}
   $boot=Get-BL42NativeObservation -Root $Root -Kind Setup -Index 2 -State Released -LogPath (Join-Path $logs ($tag+'.BootDISM.log'))
   $event.BootIndices=$boot.Metadata[0].IndexCount;$event.BootSHA=$boot.ImageSHA
   $media=[ordered]@{}
   foreach($relative in @('boot\etfsboot.com','efi\Microsoft\boot\efisys.bin','setup.exe')){
    $file=Join-Path (Join-Path $Root 'ISOFOLDER') $relative
    $media[$relative]=FileDigest $file
    if((Get-Item -LiteralPath $file).Length -le 0){throw 'C43_EMPTY_MEDIA'}
   }
   $event.BIOS=$true;$event.UEFI=$true;$event.Setup=$true
   # Revalidate all linked event files and replay the exact transition chain at seal.
   $chain=[Collections.Generic.List[object]]::new();$pin=$PreviousSHA
   for($i=$Sequence-1;$i -ge 1;$i--){
    $row=ReadPin (EventPath $i) $pin
    if($row.Schema -cne 'BlueLite.OP43.EventReceipt.v1' -or $row.Sequence -ne $i -or $row.ExportSHA -cne $ExportSHA -or $row.RuntimeAuthority -ne $false){throw 'C43_CHAIN'}
    $chain.Add($row);$pin=$row.PreviousSHA
   }
   if($pin -cne $ExportSHA){throw 'C43_CHAIN_ROOT'}
   $replayed=$initial
   for($i=$chain.Count-1;$i -ge 0;$i--){$replayed=Invoke-BL43Transition $replayed $chain[$i].Event}
   AssertContext $replayed.Context $state.Context
   foreach($name in @('Schema','ExportSHA','Sequence','Phase','Kind','Attempt','AttemptCommits','AttemptAppx','Pending','InstallSHA','RecoverySHA','RecoveryIndices','InstallCommits','AppxCommitted','SetupSHA','Failed','Sealed','RuntimeAuthority')){
    if($replayed.$name -cne $state.$name){throw "C43_CHAIN_REPLAY_$name"}
   }
   if(($replayed.Attempts -join '|') -cne ($state.Attempts -join '|') -or (Convert-BL43UTC $replayed.LastUTC) -ne (Convert-BL43UTC $state.LastUTC)){throw 'C43_CHAIN_REPLAY_ORDER'}
  }
 }
 $event.UTC=[datetimeoffset]::UtcNow.ToString('o')
 $next=Invoke-BL43Transition $state ([pscustomobject]$event)
 $receipt=[ordered]@{Schema='BlueLite.OP43.EventReceipt.v1';Sequence=$Sequence;PreviousSHA=$PreviousSHA;ExportSHA=$ExportSHA;ProducerPID=$PID;Event=$event;State=$next;RuntimeAuthority=$false}
 $h=SaveNew (EventPath $Sequence) ($receipt|ConvertTo-Json -Depth 24)
 if($Action -ceq 'Seal'){
  if(!$next.Sealed){throw 'C43_NOT_SEALED'}
  $release=[ordered]@{Schema='BlueLite.OP42.InstallReleased.v1';Context=$ctx;ExportSHA=$ExportSHA;ChainSHA=$h;ChainSequence=$Sequence;NativeExit=0;UnresolvedFailure=$false;Observation=$event.Observation;BootObservation=$boot;MediaSHA=$media;RuntimeAuthority=$false}
  $releaseSHA=SaveNew (Join-Path $logs 'OP42.InstallReleased.json') ($release|ConvertTo-Json -Depth 24)
  $null=SaveNew (Join-Path $logs 'OP42.InstallReleased.sha256') $releaseSHA
 }
 $null=SaveNew (Join-Path $logs ($tag+'.sha256')) $h
 exit 0
}catch{[Console]::Error.WriteLine($_.Exception.Message);exit 74}
