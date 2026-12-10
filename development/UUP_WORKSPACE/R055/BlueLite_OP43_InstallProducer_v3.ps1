# Development source only; no image mutation. Before/After intended for reviewed original export callsite.
[CmdletBinding()]param([Parameter(Mandatory)][ValidateSet('Before','After')][string]$Phase,[Parameter(Mandatory)][string]$Root,[Parameter(Mandatory)][string]$MetadataESD,[Parameter(Mandatory)][string]$ParentSHA,[Parameter(Mandatory)][string]$SortedSHA,[string]$BeforeSHA)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
try{
 if($PSVersionTable.PSEdition -cne 'Core' -or $PSVersionTable.PSVersion.Major -ne 7){throw 'P42_PS7'}
 $rootFull=[IO.Path]::GetFullPath($Root).TrimEnd([char]92)
 if($rootFull -cne $Root -or $Root.Length -gt 96 -or $Root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$'){throw 'P42_ROOT'}
 function Pin([string]$p,[string]$expected){
  if($expected -cnotmatch '^[A-F0-9]{64}$' -or $expected -eq ('0'*64)){throw 'P42_DIGEST'}
  $f=Get-Item -LiteralPath $p -Force
  if($f -isnot [IO.FileInfo]){throw 'P42_FILE'}
  for($n=$f;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'P42_REPARSE'}}
  if((Get-FileHash -LiteralPath $p).Hash -cne $expected){throw 'P42_PIN'}
 }
 function NewReceipt([string]$p,$v){
  $b=[Text.UTF8Encoding]::new($false).GetBytes(($v|ConvertTo-Json -Depth 12))
  $f=[IO.File]::Open($p,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
  try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
  (Get-FileHash -LiteralPath $p).Hash
 }
 $l=Join-Path $Root 'BlueLite_Logs'
 $pp=Join-Path $l 'OP38.Parent.json';$sp=Join-Path $l 'OP38.Sorted.json'
 Pin $pp $ParentSHA;Pin $sp $SortedSHA
 $p=Get-Content -LiteralPath $pp -Raw|ConvertFrom-Json
 $s=Get-Content -LiteralPath $sp -Raw|ConvertFrom-Json
 if($p.Schema -cne 'BlueLite.OP38.Parent.v1' -or $s.Schema -cne 'BlueLite.OP38.Sorted.v1' -or $s.ParentSHA -cne $ParentSHA -or $p.Root -cne $Root -or $s.Source.Root -cne $Root -or $p.RunId -cne $s.Source.RunId -or $p.Nonce -cne $s.Source.Nonce -or $p.UUID -cne $s.Source.UUID -or $p.Build -cne $s.Source.Build){throw 'P42_SOURCE'}
 $esd=[IO.Path]::GetFullPath($MetadataESD)
 if($esd -cne $MetadataESD -or (Split-Path $esd -Parent) -ine (Join-Path $Root 'UUPs') -or [IO.Path]::GetExtension($esd) -ine '.esd'){throw 'P42_ESD_SCOPE'}
 $row=@($p.Rows|Where-Object Name -ieq ([IO.Path]::GetFileName($esd)))
 if($row.Count -ne 1 -or (Get-Item -LiteralPath $esd).Length -ne $row[0].Bytes){throw 'P42_ESD_ROW'}
 Pin $esd $row[0].SHA256
 $converter=Join-Path $Root 'convert-UUP.cmd'
 $tool=Join-Path $Root 'bin\bin64\wimlib-imagex.exe'
 $found=@(& where.exe wimlib-imagex.exe)
 if($LASTEXITCODE -ne 0 -or !$found.Count -or $found[0] -ine $tool){throw 'P43_X64_TOOL_RESOLUTION'}
 $cs=(Get-FileHash -LiteralPath $converter).Hash;$ts=(Get-FileHash -LiteralPath $tool).Hash
 Pin $converter $cs;Pin $tool $ts
 $parentPid=[int](Get-CimInstance -ClassName Win32_Process -Filter "ProcessId=$PID").ParentProcessId
 $cmd=Get-Process -Id $parentPid -ErrorAction Stop
 if($cmd.ProcessName -ine 'cmd'){throw 'P42_PARENT_PROCESS'}
 $start=$cmd.StartTime.ToUniversalTime().ToString('o')
 $image=Join-Path $Root 'ISOFOLDER\sources\install.wim'
 $pre=Join-Path $l 'OP42.ExportBefore.json';$post=Join-Path $l 'OP42.ExportAfter.json'
 $context=[ordered]@{Root=$Root;RunId=$p.RunId;Nonce=$p.Nonce;UUID=$p.UUID;Build=$p.Build;ParentSHA=$ParentSHA;SortedSHA=$SortedSHA;MetadataESD=$esd;MetadataSHA=$row[0].SHA256;ConverterSHA=$cs;ToolPath=$tool;ToolSHA=$ts;ParentPID=$parentPid;ParentStartUTC=$start;Image=$image}
 if($Phase -ceq 'Before'){
  if(Test-Path -LiteralPath $image){throw 'P42_OUTPUT_EXISTS'}
  Import-Module Dism -ErrorAction Stop
  if((Get-Command Get-WindowsImage).CommandType -ne 'Cmdlet'){throw 'P42_NATIVE'}
  $hits=@(Get-WindowsImage -Mounted -LogPath (Join-Path $l 'OP42.ExportBeforeDISM.log')|Where-Object{[string]$_.ImagePath -ieq $image -or [string]$_.Path -ieq (Join-Path $Root 'M')})
  if($hits.Count){throw 'P42_EXISTING_TARGET'}
  $h=NewReceipt $pre ([ordered]@{Schema='BlueLite.OP42.ExportBefore.v1';Context=$context;UTC=[datetimeoffset]::UtcNow.ToString('o');OutputAbsent=$true;TargetCount=0;RuntimeAuthority=$false})
  $pin=[IO.File]::Open((Join-Path $l 'OP42.ExportBefore.sha256'),[IO.FileMode]::CreateNew)
  try{$b=[Text.Encoding]::ASCII.GetBytes($h);$pin.Write($b,0,$b.Length)}finally{$pin.Dispose()}
 }else{
  Pin $pre $BeforeSHA
  $b=Get-Content -LiteralPath $pre -Raw|ConvertFrom-Json
  if($b.Schema -cne 'BlueLite.OP42.ExportBefore.v1' -or !$b.OutputAbsent -or $b.TargetCount -ne 0){throw 'P42_BEFORE'}
  foreach($k in $context.Keys){
   if($k -ceq 'ParentStartUTC'){
    if(([datetimeoffset]$b.Context.$k).UtcTicks -ne ([datetimeoffset]$context[$k]).UtcTicks){throw 'P43_PARENT_TIME'}
   }elseif($b.Context.$k -cne $context[$k]){throw "P42_CONTEXT_$k"}
  }
  if(([datetimeoffset]$b.UTC).ToUniversalTime() -gt [datetimeoffset]::UtcNow){throw 'P42_TIME'}
  . (Join-Path $PSScriptRoot 'BlueLite_OP43_NativeObservation_v2.ps1')
  $o=Get-BL42NativeObservation -Root $Root -Kind Install -Index 1 -State Baseline -LogPath (Join-Path $l 'OP42.ExportAfterDISM.log')
  $h=NewReceipt $post ([ordered]@{Schema='BlueLite.OP42.ExportAfter.v1';Context=$context;BeforeSHA=$BeforeSHA;Observation=$o;UTC=[datetimeoffset]::UtcNow.ToString('o');RuntimeAuthority=$false})
  $pin=[IO.File]::Open((Join-Path $l 'OP42.ExportAfter.sha256'),[IO.FileMode]::CreateNew)
  try{$bytes=[Text.Encoding]::ASCII.GetBytes($h);$pin.Write($bytes,0,$bytes.Length)}finally{$pin.Dispose()}
 }
 exit 0
}catch{[Console]::Error.WriteLine($_.Exception.Message);exit 74}
