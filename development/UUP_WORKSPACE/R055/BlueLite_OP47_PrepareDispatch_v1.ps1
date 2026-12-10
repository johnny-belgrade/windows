# Source-only preparation. No converter, native hive/mount or image execution.
[CmdletBinding()]param(
 [Parameter(Mandatory)][ValidateSet('Preview','Ready')][string]$Mode,
 [Parameter(Mandatory)][string]$Stage,
 [string]$ArchivePath,[string]$ArchiveSHA256,[string]$ExpectedUUID,[string]$ExpectedBuild
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
function Need([bool]$ok,[string]$why){if(!$ok){throw "OP47_HOLD $why"}}
function SHA([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function NoLink([string]$p){for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){Need (!(($n.Attributes -band [IO.FileAttributes]::ReparsePoint))) "REPARSE $p"}}
function SaveNew([string]$p,[string]$s){
 $b=[Text.UTF8Encoding]::new($false).GetBytes($s)
 $f=[IO.File]::Open($p,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
 SHA $p
}
Need ($PSVersionTable.PSVersion -ge [version]'7.5') 'PS7.5+'
$root=[IO.Path]::GetFullPath($Stage).TrimEnd([char]92)
Need ($root -ceq $Stage -and $root.Length -le 96 -and $root -match '^C:\\work\\[A-Za-z0-9_.\\-]+$') 'ROOT'
NoLink $root
$bl=Join-Path $root 'BlueLite'
$logs=Join-Path $root 'BlueLite_Logs'
NoLink $bl;NoLink $logs
Need ($PSScriptRoot -ieq $bl) 'MODULE_ROOT'
$pins=[ordered]@{
 'BlueLite_OP44_ContextPatcher_v1.ps1'='88572E845602516A266D414DF45EFBC7DA9A84C6E20A9016142054EB99ADB2C2'
 'BlueLite_OP44_ContextDelta_v1.json'='EC7F0CE1C795ADB663E9ED33FAB56D9DBB84FA7D3BD630A5F4FF10DC7D3AF262'
 'BlueLite_OP45_RuntimeOverlay_v2.ps1'='B4F8A071924A9CC9464A2FEC6F027D4634DAFD2C6C9D0FFC92E55E6F9B0F4EB5'
 'BlueLite_OP46_CbsSourceOverlay_v1.ps1'='0B5456D114D204A73B8A0A8884C071CDC5BB689355811E3E6CA75B64AAE47921'
 'BlueLite_OP46_DispatchContract_v5.ps1'='6CB3666D51B40CA5CE93B3CECACDD63DAD742A682130AE7B68D033B5266AD734'
 'BlueLite_OP38_SourceGate_v1.ps1'='85C0F4884C8736822D0EE79D60E044250AF4F38327C5178CBD01F110A27F2A7B'
 'BlueLite_SourceBinding_R055_OP35B1_v1.ps1'='B004A62E444712AF86C54E3E4F964D0057DC863DBF0DE44E06C2B427FF8E8AB3'
 'BlueLite_AppxStageGate_R055_OP34_v2.ps1'='7B2DA07567C804735295B1508499561B1666D22A2F2ED5FA3CFC7028B2A934C7'
 'BlueLite_RunSourceReceipt_R055_OP36_v1.ps1'='DA6E9D472C265C698BEC9E83F0CFE297A18D9B6F097AFFEB5A60DD21ED35A379'
 'BlueLite_CompletePayloadReceipt_R055_OP37_v1.ps1'='C9E28EE5D141EB26E365AE5FA781BF71EA9BDADF3D18FCCE63A083C2039E3168'
}
foreach($n in $pins.Keys){$p=Join-Path $bl $n;NoLink $p;Need ((SHA $p) -ceq $pins[$n]) "MODULE_SHA $n"}
$inputFile=Join-Path $root 'convert-UUP.cmd'
$p44=Join-Path $root 'convert-UUP.OP44-preview.cmd'
$p45=Join-Path $root 'convert-UUP.OP45-runtime-v2.cmd'
$p46=Join-Path $root 'convert-UUP.OP46-cbs-v1.cmd'
$receipt=Join-Path $logs 'OP47.Prepared.json'
$receiptPin=Join-Path $logs 'OP47.Prepared.sha256'
NoLink $inputFile
$sourceSHA=SHA $inputFile
foreach($p in @($p44,$p45,$p46,$receipt,$receiptPin)){Need (!(Test-Path -LiteralPath $p)) "OUTPUT_EXISTS $p"}
foreach($n in @('M','S','F','H','L','temp','ISOFOLDER')){Need (!(Test-Path -LiteralPath (Join-Path $root $n))) "WORKSPACE_EXISTS $n"}
if($Mode -ceq 'Ready'){
 Need (Test-Path -LiteralPath (Join-Path $root 'UUPs') -PathType Container) 'RAW_PAYLOAD_MISSING'
 Need ($ArchiveSHA256 -cmatch '^[A-F0-9]{64}$' -and $ExpectedUUID -match '^[0-9a-f-]{36}$' -and $ExpectedBuild -match '^26300\.\d+$') 'SOURCE_ID'
 NoLink $ArchivePath;Need ((SHA $ArchivePath) -ceq $ArchiveSHA256) 'ARCHIVE'
 foreach($n in @('OP38.Parent.json','OP38.Parent.sha256','OP38.Sorted.json','OP38.Sorted.sha256')){Need (!(Test-Path -LiteralPath (Join-Path $logs $n))) "RECEIPT_EXISTS $n"}
}
$a=& (Join-Path $bl 'BlueLite_OP44_ContextPatcher_v1.ps1') -InputPath $inputFile -OutputPath $p44
Need ($a.RunAllowed -eq $false -and $a.InputSHA -ceq $sourceSHA -and $a.OutputSHA -ceq (SHA $p44)) 'PATCH44'
$b=& (Join-Path $bl 'BlueLite_OP45_RuntimeOverlay_v2.ps1') -InputPath $p44 -OutputPath $p45
Need ($b.RunAllowed -eq $false -and $b.InputSHA -ceq $a.OutputSHA -and $b.OutputSHA -ceq (SHA $p45)) 'PATCH45'
$c=& (Join-Path $bl 'BlueLite_OP46_CbsSourceOverlay_v1.ps1') -InputPath $p45 -OutputPath $p46
Need ($c.RunAllowed -eq $false -and $c.InputSHA -ceq $b.OutputSHA -and $c.OutputSHA -ceq (SHA $p46)) 'PATCH46'
Need ((SHA $inputFile) -ceq $sourceSHA) 'ORIGINAL_CHANGED'
$lines=[IO.File]::ReadAllLines($p46)
Need ($lines[4] -ceq 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -and $lines[5] -ceq 'exit /b 74') 'GUARD'
$ready=$null
if($Mode -ceq 'Ready'){
 $ps=Join-Path $PSHOME 'pwsh.exe'
 & $ps -NoProfile -NonInteractive -File (Join-Path $bl 'BlueLite_OP38_SourceGate_v1.ps1') -Mode Parent -Root $root -Archive $ArchivePath -ArchiveSHA $ArchiveSHA256
 Need ($LASTEXITCODE -eq 0) 'PARENT_EXIT'
 $parent=Join-Path $logs 'OP38.Parent.json'
 $ph=[IO.File]::ReadAllText((Join-Path $logs 'OP38.Parent.sha256'))
 Need ($ph -cmatch '^[A-F0-9]{64}$' -and (SHA $parent) -ceq $ph) 'PARENT_PIN'
 $ready=& (Join-Path $bl 'BlueLite_OP46_DispatchContract_v5.ps1') -Stage $root -ParentPath $parent -ParentSHA256 $ph -ArchivePath $ArchivePath -ArchiveSHA256 $ArchiveSHA256 -ExpectedUUID $ExpectedUUID -ExpectedBuild $ExpectedBuild -GuardedConverter $p46 -GuardedSHA256 $c.OutputSHA
 Need ($ready.Schema -ceq 'BlueLite.OP46.DispatchEvidence.v1' -and $ready.Status -ceq 'SOURCE_READINESS_ONLY' -and $ready.RunAllowed -eq $false -and $ready.RuntimeAuthority -eq $false -and $ready.ParentSHA256 -ceq $ph -and $ready.GuardedSHA256 -ceq $c.OutputSHA) 'DISPATCH'
}
$j=[ordered]@{Schema='BlueLite.OP47.Prepared.v1';Mode=$Mode;Stage=$root;PID=$PID;UTC=[DateTimeOffset]::UtcNow.ToString('o');OrdinarySHA=$sourceSHA;ContextSHA=$a.OutputSHA;RuntimeSHA=$b.OutputSHA;GuardedSHA=$c.OutputSHA;GuardedConverter=$p46;ModulePins=$pins;Readiness=$ready;NativeConverter='NOT_RUN';NativeMount='NOT_RUN';NativeAlias='NOT_RUN';RunAllowed=$false;RuntimeAuthority=$false}
$h=SaveNew $receipt ($j|ConvertTo-Json -Depth 12)
$null=SaveNew $receiptPin $h
Need ((SHA $receipt) -ceq [IO.File]::ReadAllText($receiptPin)) 'RECEIPT_READBACK'
[pscustomobject]@{Status='PASS_SOURCE_PREPARATION_ONLY';Mode=$Mode;Receipt=$receipt;ReceiptSHA=$h;GuardedSHA=$c.OutputSHA;RunAllowed=$false}
