# Read-only caller/release observer; does not launch a converter or grant execution authority.
[CmdletBinding()]param(
 [Parameter(Mandatory)][ValidateSet('CallerProbe','Release')][string]$Mode,
 [Parameter(Mandatory)][string]$Stage,
 [string]$PreparedSHA,[string]$InstallReleaseSHA,[string]$PromotedSHA,[string]$CanonicalSHA
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
function Need([bool]$ok,[string]$why){if(!$ok){throw "OP48_RELEASE_HOLD $why"}}
function SHA([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function NoLink([string]$p){for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){Need (!(($n.Attributes -band [IO.FileAttributes]::ReparsePoint))) "LINK $p"}}
function Pin([string]$p,[string]$h){Need ($h -cmatch '^[A-F0-9]{64}$' -and $h -ne ('0'*64)) 'SHA_FORMAT';Need (Test-Path -LiteralPath $p -PathType Leaf) "MISSING $p";NoLink $p;Need ((SHA $p) -ceq $h) "SHA $p"}
function ReadPin([string]$p,[string]$h){Pin $p $h;[IO.File]::ReadAllText($p)|ConvertFrom-Json -DateKind String}
function UTC([string]$s){[DateTimeOffset]::Parse($s,[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None).ToUniversalTime()}
Need ($PSVersionTable.PSVersion -ge [version]'7.5') 'PS'
$root=[IO.Path]::GetFullPath($Stage).TrimEnd([char]92)
Need ($root -ceq $Stage -and $root.Length -le 96 -and $root -match '^C:\\work\\[A-Za-z0-9_.\\-]+$') 'ROOT'
NoLink $root
function Caller {
 $pid2=[int](Get-CimInstance -ClassName Win32_Process -Filter "ProcessId=$PID").ParentProcessId
 $p2=Get-Process -Id $pid2 -ErrorAction Stop
 Need ($p2.ProcessName -ieq 'cmd') 'DIRECT_CMD_CALLER'
 [pscustomobject]@{PID=$pid2;Name=$p2.ProcessName;StartUTC=$p2.StartTime.ToUniversalTime().ToString('o')}
}
if($Mode -ceq 'CallerProbe'){
 $caller=Caller
 [pscustomobject]@{Schema='BlueLite.OP48.CallerProbe.v1';Mode=$Mode;Stage=$root;ObserverPID=$PID;CallerPID=$caller.PID;CallerName=$caller.Name;CallerStartUTC=$caller.StartUTC;NativeConverter='NOT_RUN';RunAllowed=$false;RuntimeAuthority=$false}
 return
}
$l=Join-Path $root 'BlueLite_Logs'
$releasePath=Join-Path $l 'OP42.InstallReleased.json'
Need (Test-Path -LiteralPath $releasePath -PathType Leaf) 'INSTALL_RELEASE_MISSING'
$j=ReadPin (Join-Path $l 'OP47.Prepared.json') $PreparedSHA
Need ($j.Schema -ceq 'BlueLite.OP47.Prepared.v1' -and $j.Mode -ceq 'Ready' -and $j.Stage -ceq $root -and $j.RuntimeAuthority -eq $false -and $j.RunAllowed -eq $false) 'PREPARED'
$r=ReadPin $releasePath $InstallReleaseSHA
Need ($r.Schema -ceq 'BlueLite.OP42.InstallReleased.v1' -and $r.RuntimeAuthority -eq $false -and $r.NativeExit -eq 0 -and $r.UnresolvedFailure -eq $false) 'INSTALL_RELEASE'
$c=$r.Context;$x=$j.Readiness
Need ($c.Root -ceq $root -and $c.RunId -ceq $x.RunId -and $c.Nonce -ceq $x.Nonce -and $c.Build -ceq $x.Build -and $c.UUID -ceq $x.UUID -and $c.ParentSHA -ceq $x.ParentSHA256 -and $c.ConverterSHA -ceq $CanonicalSHA) 'CONTEXT'
$caller=Caller
Need ($caller.PID -eq $c.ParentPID -and (UTC $caller.StartUTC) -eq (UTC $c.ParentStartUTC)) 'CALLER_CONTEXT'
Pin (Join-Path $root 'convert-UUP.cmd') $CanonicalSHA
$p=ReadPin (Join-Path $l 'OP38.Parent.json') $c.ParentSHA
$s=ReadPin (Join-Path $l 'OP38.Sorted.json') $c.SortedSHA
$e=ReadPin (Join-Path $l 'OP42.ExportAfter.json') $r.ExportSHA
Need ($p.Schema -ceq 'BlueLite.OP38.Parent.v1' -and $s.Schema -ceq 'BlueLite.OP38.Sorted.v1' -and $e.Schema -ceq 'BlueLite.OP42.ExportAfter.v1' -and $p.Root -ceq $root -and $p.RunId -ceq $c.RunId -and $p.Nonce -ceq $c.Nonce -and $p.Build -ceq $c.Build -and $p.UUID -ceq $c.UUID -and $s.ParentSHA -ceq $c.ParentSHA -and $s.Source.RunId -ceq $c.RunId -and $s.Source.Nonce -ceq $c.Nonce) 'SOURCE_CHAIN'
foreach($n in @('Root','RunId','Nonce','UUID','Build','ParentSHA','SortedSHA','MetadataESD','MetadataSHA','ConverterSHA','ToolPath','ToolSHA','ParentPID','Image')){Need ($e.Context.$n -ceq $c.$n) "EXPORT_CONTEXT $n"}
Need ((UTC $e.Context.ParentStartUTC) -eq (UTC $c.ParentStartUTC)) 'EXPORT_CALLER'
Need ($r.ChainSequence -ge 1 -and $r.ChainSequence -le 999999) 'SEQUENCE'
$seal=ReadPin (Join-Path $l ('OP43.Event.{0:D6}.json' -f [int]$r.ChainSequence)) $r.ChainSHA
Need ($seal.Schema -ceq 'BlueLite.OP43.EventReceipt.v1' -and $seal.Sequence -eq $r.ChainSequence -and $seal.ExportSHA -ceq $r.ExportSHA -and $seal.Event.Action -ceq 'Seal' -and $seal.State.Sealed -eq $true -and $seal.State.Failed -eq $false -and $seal.State.InstallSHA -ceq $r.Observation.ImageSHA -and $seal.State.SetupSHA -ceq $r.BootObservation.ImageSHA) 'SEAL'
$f=ReadPin (Join-Path $l 'OP42.Final.Promoted.json') $PromotedSHA
Need ($f.Schema -ceq 'BlueLite.OP42.FinalObservation.v1' -and $f.Phase -ceq 'Promoted' -and $f.RuntimeAuthority -eq $false -and $f.RunId -ceq $c.RunId -and $f.Nonce -ceq $c.Nonce -and $f.ParentSHA -ceq $c.ParentSHA -and $f.SortedSHA -ceq $c.SortedSHA -and $f.InstallReleaseSHA -ceq $InstallReleaseSHA -and $f.Attempt -cmatch '^[a-f0-9]{32}$') 'PROMOTED_CONTEXT'
$im=Join-Path $root 'ISOFOLDER\sources\install.wim'
Need ($f.Observation.Schema -ceq 'BlueLite.OP42.NativeObservation.v1' -and $f.Observation.Kind -ceq 'Final' -and $f.Observation.State -ceq 'Released' -and $f.Observation.Root -ceq $root -and $f.Observation.Image -ceq $im -and $f.Observation.Index -eq 1 -and $f.Observation.TargetCount -eq 0) 'PROMOTED_OBSERVATION'
$native=Join-Path $root 'BlueLite\BlueLite_OP43_NativeObservation_v2.ps1'
Pin $native '71DEF55A101F4D6F81D09523E50009AA38CFA7F10E91AE7B0BF6EB3F20416540'
. $native
$final=Get-BL42NativeObservation -Root $root -Kind Final -Index 1 -State Released -LogPath (Join-Path $l 'OP48.FinalRelease.DISM.log')
$boot=Get-BL42NativeObservation -Root $root -Kind Setup -Index 2 -State Released -LogPath (Join-Path $l 'OP48.SetupRelease.DISM.log')
Need ($final.ImageSHA -ceq $f.Observation.ImageSHA -and $final.ImageBytes -eq $f.Observation.ImageBytes -and $final.Metadata[0].Version -ceq ('10.0.'+$c.Build) -and $final.Metadata[0].IndexCount -eq 1 -and $final.Metadata[0].Edition -ieq 'Professional' -and $final.Metadata[0].Architecture -eq 9) 'FINAL_IDENTITY'
Need ($boot.ImageSHA -ceq $r.BootObservation.ImageSHA -and $boot.Metadata[0].IndexCount -eq 2) 'SETUP_IDENTITY'
foreach($n in @('boot\etfsboot.com','efi\Microsoft\boot\efisys.bin','setup.exe')){Pin (Join-Path (Join-Path $root 'ISOFOLDER') $n) $r.MediaSHA.$n}
$aliases=@("BL45_$($c.RunId)_SOFTWARE","BL45_$($c.RunId)_COMPONENTS","BL42_$($c.RunId)_$($f.Attempt)_SOFTWARE","BL42_$($c.RunId)_$($f.Attempt)_SYSTEM")
foreach($n in $aliases){Need (!(Test-Path -LiteralPath ('Registry::HKEY_LOCAL_MACHINE\'+$n) -ErrorAction Stop)) "ALIAS $n"}
$caller2=Caller
Need ($caller2.PID -eq $caller.PID -and $caller2.StartUTC -ceq $caller.StartUTC) 'CALLER_CHANGED'
[pscustomobject]@{Schema='BlueLite.OP48.FinalReleaseEvidence.v1';Stage=$root;RunId=$c.RunId;Nonce=$c.Nonce;Build=$c.Build;PreparedSHA=$PreparedSHA;InstallReleaseSHA=$InstallReleaseSHA;PromotedSHA=$PromotedSHA;CanonicalSHA=$CanonicalSHA;CallerPID=$caller.PID;CallerStartUTC=$caller.StartUTC;FinalSHA=$final.ImageSHA;FinalBytes=$final.ImageBytes;SetupSHA=$boot.ImageSHA;BootIndices=2;AbsentAliases=$aliases;PhysicalISO='NOT_RUN';RunAllowed=$false;RuntimeAuthority=$false}
