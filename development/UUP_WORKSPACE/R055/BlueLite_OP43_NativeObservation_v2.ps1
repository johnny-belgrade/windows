# Native PS7 read-only observations. Does not mount, service, release or grant authority.
Set-StrictMode -Version Latest
function Get-BL42NativeObservation {
 [CmdletBinding()]param(
 [Parameter(Mandatory)][string]$Root,
 [Parameter(Mandatory)][ValidateSet('Install','Recovery','Setup','Final')][string]$Kind,
 [Parameter(Mandatory)][int]$Index,
 [Parameter(Mandatory)][ValidateSet('Baseline','Mounted','Released')][string]$State,
 [Parameter(Mandatory)][string]$LogPath
 )
 $ErrorActionPreference='Stop'
 if($PSVersionTable.PSEdition -cne 'Core' -or $PSVersionTable.PSVersion.Major -ne 7){throw 'O42_PS7_REQUIRED'}
 $rootFull=[IO.Path]::GetFullPath($Root).TrimEnd([char]92)
 if($rootFull -cne $Root -or $Root.Length -gt 96 -or $Root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$'){throw 'O42_ROOT'}
 function Check-Path([string]$Path,[bool]$Required){
  $full=[IO.Path]::GetFullPath($Path)
  if($full -cne $Path -or !$full.StartsWith('C:\work\',[StringComparison]::OrdinalIgnoreCase)){throw 'O42_PATH'}
  if($Required -and !(Test-Path -LiteralPath $full)){throw 'O42_MISSING'}
  $q=$full
  while($q){
   if(Test-Path -LiteralPath $q){$f=Get-Item -LiteralPath $q -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'O42_REPARSE'}}
   $q=[IO.Path]::GetDirectoryName($q)
  }
 }
 Check-Path $Root $true
 $profiles=@{
 Install=@{Image='ISOFOLDER\sources\install.wim';Target='M';Indices=@(1)}
 Recovery=@{Image='temp\winre.wim';Target='M';Indices=@(1)}
 Setup=@{Image='ISOFOLDER\sources\boot.wim';Target='M';Indices=@(1,2)}
 Final=@{Image='ISOFOLDER\sources\install.wim';Target='F\M';Indices=@(1)}
 }
 $p=$profiles[$Kind]
 if($Index -notin $p.Indices){throw 'O42_INDEX'}
 $image=Join-Path $Root $p.Image
 $target=Join-Path $Root $p.Target
 Check-Path $image $true
 Check-Path $target ($State -ceq 'Mounted')
 if((Split-Path $LogPath -Parent) -cne (Join-Path $Root 'BlueLite_Logs') -or (Test-Path -LiteralPath $LogPath)){throw 'O43_LOG_SCOPE'}
 Check-Path $LogPath $false
 if(!(Test-Path -LiteralPath (Split-Path $LogPath -Parent) -PathType Container)){throw 'O42_LOG_PARENT'}
 if(!(Test-Path -LiteralPath $image -PathType Leaf)){throw 'O42_IMAGE'}
 if((Test-Path -LiteralPath $target) -and !(Test-Path -LiteralPath $target -PathType Container)){throw 'O42_TARGET'}
 Import-Module Dism -ErrorAction Stop
 $cmd=Get-Command Get-WindowsImage -ErrorAction Stop
 if($cmd.CommandType -ne 'Cmdlet' -or $cmd.ModuleName -ne 'Dism' -or @(Get-PSSession|Where-Object Name -eq 'WinPSCompatSession').Count){throw 'O42_NATIVE_MODULE'}
 function Read-Inventory {
  @(Get-WindowsImage -Mounted -LogPath $LogPath -ErrorAction Stop|ForEach-Object{
   [pscustomobject]@{Path=[string]$_.Path;ImagePath=[string]$_.ImagePath;Index=[int]$_.ImageIndex;Status=[string]$_.MountStatus;Mode=[string]$_.MountMode}
  })
 }
 function Select-Target([object[]]$Rows){
  @($Rows|Where-Object{$_.Path.TrimEnd([char]92) -ieq $target -or $_.ImagePath -ieq $image})
 }
 $start=[datetimeoffset]::UtcNow
 $all=@(Read-Inventory);$hits=@(Select-Target $all)
 $sha=$null;$bytes=$null;$details=@();$dirEntries=$null
 if($State -ceq 'Mounted'){
  if($hits.Count -ne 1 -or $hits[0].Path.TrimEnd([char]92) -ine $target -or $hits[0].ImagePath -ine $image -or $hits[0].Index -ne $Index -or $hits[0].Status -ine 'Ok' -or $hits[0].Mode -ine 'ReadWrite'){throw 'O42_MOUNTED_TUPLE'}
 }else{
  if($hits.Count){throw 'O42_ACTIVE_TARGET'}
  $dirEntries=if(Test-Path -LiteralPath $target){@(Get-ChildItem -LiteralPath $target -Force).Count}else{0}
  if($dirEntries -ne 0){throw 'O42_TARGET_NONEMPTY'}
  $list=@(Get-WindowsImage -ImagePath $image -LogPath $LogPath -ErrorAction Stop)
  if($Index -notin @($list|ForEach-Object{[int]$_.ImageIndex})){throw 'O42_IMAGE_INDEX'}
  if($Kind -in 'Install','Final' -and $list.Count -ne 1){throw 'O42_SINGLE_INDEX'}
  if($Kind -ceq 'Recovery' -and $list.Count -notin @(1,2)){throw 'O43_RECOVERY_INDEX_COUNT'}
  $d=Get-WindowsImage -ImagePath $image -Index $Index -LogPath $LogPath -ErrorAction Stop
  if($Kind -in 'Install','Final' -and ($d.EditionId -ine 'Professional' -or [int]$d.Architecture -ne 9)){throw 'O42_PROFILE'}
  $details=@([pscustomobject]@{IndexCount=$list.Count;Index=[int]$d.ImageIndex;Version=[string]$d.Version;Edition=[string]$d.EditionId;Architecture=[int]$d.Architecture;NativeType=$d.GetType().FullName})
  $file=[IO.File]::Open($image,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
  try{$bytes=$file.Length;$sha=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($file))}finally{$file.Dispose()}
 }
 $after=@(Read-Inventory);$hits2=@(Select-Target $after)
 if(($hits|ConvertTo-Json -Depth 4 -Compress) -cne ($hits2|ConvertTo-Json -Depth 4 -Compress)){throw 'O42_OBSERVATION_CHANGED'}
 [pscustomobject]@{Schema='BlueLite.OP42.NativeObservation.v1';State=$State;Root=$Root;Kind=$Kind;Image=$image;Target=$target;Index=$Index;ObservedUTC=$start.ToString('o');CompletedUTC=[datetimeoffset]::UtcNow.ToString('o');PID=$PID;PSVersion=$PSVersionTable.PSVersion.ToString();PSPath=(Get-Process -Id $PID).Path;ModuleVersion=(Get-Module Dism).Version.ToString();TargetCount=$hits.Count;TotalNativeRowsBefore=$all.Count;TotalNativeRowsAfter=$after.Count;Rows=$hits;DirectoryEntries=$dirEntries;ImageSHA=$sha;ImageBytes=$bytes;Metadata=$details;RuntimeAuthority=$false}
}
function Save-BL42Observation([object]$Observation,[string]$Path){
 if($Observation.RuntimeAuthority -ne $false){throw 'O42_AUTHORITY'}
 $b=[Text.UTF8Encoding]::new($false).GetBytes(($Observation|ConvertTo-Json -Depth 12))
 $f=[IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
 (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}
