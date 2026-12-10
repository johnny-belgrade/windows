# Read-only entry evidence. Does not promote, launch or alter converter, image or registry.
[CmdletBinding()]param([Parameter(Mandatory)][string]$Stage,[Parameter(Mandatory)][string]$PreparedSHA256,[Parameter(Mandatory)][string]$Archive,[Parameter(Mandatory)][string]$ArchiveSHA256)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
function Need([bool]$ok,[string]$why){if(!$ok){throw "OP48_ENTRY_HOLD $why"}}
function Hash([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function NoLink([string]$p){for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){Need (!(($n.Attributes -band [IO.FileAttributes]::ReparsePoint))) "LINK $p"}}
function Pin([string]$p,[string]$sha){Need ($sha -cmatch '^[A-F0-9]{64}$' -and $sha -ne ('0'*64)) 'SHA_FORMAT';NoLink $p;Need ((Hash $p) -ceq $sha) "SHA $p"}
function ReadPinned([string]$p,[string]$sha){Pin $p $sha;[IO.File]::ReadAllText($p)|ConvertFrom-Json -DateKind String}
Need ($PSVersionTable.PSVersion -ge [version]'7.5') 'PS'
$root=[IO.Path]::GetFullPath($Stage).TrimEnd([char]92)
Need ($root -ceq $Stage -and $root.Length -le 96 -and $root -match '^C:\\work\\[A-Za-z0-9_.\\-]+$') 'ROOT'
NoLink $root
$l=Join-Path $root 'BlueLite_Logs'
$pp=Join-Path $l 'OP47.Prepared.json'
$j=ReadPinned $pp $PreparedSHA256
Need ([IO.File]::ReadAllText((Join-Path $l 'OP47.Prepared.sha256')) -ceq $PreparedSHA256) 'PREPARED_SIDECAR'
Need ($j.Schema -ceq 'BlueLite.OP47.Prepared.v1' -and $j.Mode -ceq 'Ready' -and $j.Stage -ceq $root -and $j.RunAllowed -eq $false -and $j.RuntimeAuthority -eq $false) 'PREPARED_SCHEMA'
$x=$j.Readiness
Need ($x.Schema -ceq 'BlueLite.OP46.DispatchEvidence.v1' -and $x.Status -ceq 'SOURCE_READINESS_ONLY' -and $x.Stage -ceq $root -and $x.RunAllowed -eq $false -and $x.RuntimeAuthority -eq $false) 'READINESS_SCHEMA'
$p=ReadPinned (Join-Path $l 'OP38.Parent.json') $x.ParentSHA256
Need ([IO.File]::ReadAllText((Join-Path $l 'OP38.Parent.sha256')) -ceq $x.ParentSHA256) 'PARENT_SIDECAR'
Need ($p.Schema -ceq 'BlueLite.OP38.Parent.v1' -and $p.Root -ceq $root -and $p.RunId -ceq $x.RunId -and $p.Nonce -ceq $x.Nonce -and $p.UUID -ceq $x.UUID -and $p.Build -ceq $x.Build -and $p.RuntimeAuthority -eq $false -and $p.Build -match '^26300\.\d+$' -and $p.RunId -cmatch '^[a-f0-9]{32}$') 'PARENT_CONTEXT'
$now=[DateTimeOffset]::UtcNow
$times=@($p.UTC,$j.UTC)|ForEach-Object{[DateTimeOffset]::ParseExact($_,'o',[Globalization.CultureInfo]::InvariantCulture)}
Need ($times[1] -ge $times[0] -and ($now-$times[0]).TotalMinutes -ge -1 -and ($now-$times[0]).TotalMinutes -le 30 -and ($now-$times[1]).TotalMinutes -ge -1) 'FRESHNESS'
Pin $Archive $ArchiveSHA256
Need ($p.ArchiveSHA -ceq $ArchiveSHA256 -and $x.ArchiveSHA256 -ceq $ArchiveSHA256) 'ARCHIVE'
$names=@('BlueLite_OP44_ContextPatcher_v1.ps1','BlueLite_OP44_ContextDelta_v1.json','BlueLite_OP45_RuntimeOverlay_v2.ps1','BlueLite_OP46_CbsSourceOverlay_v1.ps1','BlueLite_OP46_DispatchContract_v5.ps1','BlueLite_OP38_SourceGate_v1.ps1','BlueLite_SourceBinding_R055_OP35B1_v1.ps1','BlueLite_AppxStageGate_R055_OP34_v2.ps1','BlueLite_RunSourceReceipt_R055_OP36_v1.ps1','BlueLite_CompletePayloadReceipt_R055_OP37_v1.ps1')
Need (@($j.ModulePins.PSObject.Properties).Count -eq 10) 'MODULE_COUNT'
foreach($n in $names){Pin (Join-Path $root ('BlueLite\'+$n)) $j.ModulePins.$n}
Pin (Join-Path $root 'BlueLite\BlueLite_OP47_PrepareDispatch_v1.ps1') 'CAEBBABFC23CB7226AC27A1E6B44696FCF8F48DB2C703E78429FCD49ED29CF6B'
$files=[ordered]@{'convert-UUP.cmd'=$j.OrdinarySHA;'convert-UUP.OP44-preview.cmd'=$j.ContextSHA;'convert-UUP.OP45-runtime-v2.cmd'=$j.RuntimeSHA;'convert-UUP.OP46-cbs-v1.cmd'=$j.GuardedSHA}
foreach($n in $files.Keys){Pin (Join-Path $root $n) $files[$n]}
Need ($j.GuardedConverter -ceq (Join-Path $root 'convert-UUP.OP46-cbs-v1.cmd') -and $j.GuardedSHA -ceq $x.GuardedSHA256) 'GUARDED_PATH'
$a=[IO.File]::ReadAllLines($j.GuardedConverter)
Need ($a[4] -ceq 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -and $a[5] -ceq 'exit /b 74') 'GUARD'
$raw=Join-Path $root 'UUPs';NoLink $raw
$entries=@(Get-ChildItem -LiteralPath $raw -Force)
Need ($entries.Count -eq $p.Rows.Count+$x.VendorMarkerCount -and $p.Rows.Count -eq $x.Rows -and $p.Rows.Count -gt 0) 'PAYLOAD_COUNT'
$seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach($row in $p.Rows){
 Need ($row.Name -ceq [IO.Path]::GetFileName($row.Name) -and $seen.Add($row.Name)) 'PAYLOAD_NAME'
 $f=Join-Path $raw $row.Name
 Need ((Get-Item -LiteralPath $f).Length -eq $row.Bytes) 'PAYLOAD_SIZE'
 Pin $f $row.SHA256
}
if($x.VendorMarkerCount -eq 1){Pin (Join-Path $raw '.README') 'BC42527DEAE7F8D2E5645015CD1A6C11153DA791777D6CCBE9EF71B3AE86B244'}else{Need ($x.VendorMarkerCount -eq 0) 'MARKER'}
foreach($n in @('M','S','F','H','L','temp','ISOFOLDER')){Need (!(Test-Path -LiteralPath (Join-Path $root $n))) "WORKSPACE $n"}
foreach($n in $p.Pins){Pin $n.Path $n.SHA256}
Need ($p.Pins.Count -eq 8) 'SOURCE_PINS'
Import-Module Dism -ErrorAction Stop
Need ((Get-Command Get-WindowsImage).CommandType -eq 'Cmdlet') 'DISM'
$mounts=@(Get-WindowsImage -Mounted -LogPath (Join-Path $l 'OP48.EntryReadOnly.DISM.log'))
Need ($mounts.Count -eq 0) 'NATIVE_MOUNTS'
$aliases=@("BL45_$($p.RunId)_SOFTWARE","BL45_$($p.RunId)_COMPONENTS")
foreach($alias in $aliases){Need (!(Test-Path -LiteralPath ("Registry::HKEY_LOCAL_MACHINE\"+$alias) -ErrorAction Stop)) "ALIAS $alias"}
$ppid=[int](Get-CimInstance -ClassName Win32_Process -Filter "ProcessId=$PID").ParentProcessId
$caller=Get-Process -Id $ppid -ErrorAction Stop
[pscustomobject]@{Schema='BlueLite.OP48.EntryEvidence.v1';Stage=$root;PreparedSHA=$PreparedSHA256;ParentSHA=$x.ParentSHA256;RunId=$p.RunId;Nonce=$p.Nonce;Build=$p.Build;UUID=$p.UUID;ArchiveSHA=$ArchiveSHA256;CanonicalSHA=$j.OrdinarySHA;GuardedSHA=$j.GuardedSHA;Rows=$p.Rows.Count;NativeMountRows=$mounts.Count;AbsentAliases=$aliases;ObserverPID=$PID;CallerPID=$ppid;CallerName=$caller.ProcessName;CallerStartUTC=$caller.StartTime.ToUniversalTime().ToString('o');ObservedUTC=[DateTimeOffset]::UtcNow.ToString('o');CanonicalPromotion='NOT_RUN';NativeConverter='NOT_RUN';RunAllowed=$false;RuntimeAuthority=$false}
