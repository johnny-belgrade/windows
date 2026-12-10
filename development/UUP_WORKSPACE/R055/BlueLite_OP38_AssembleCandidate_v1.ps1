[CmdletBinding()]param()
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$base='C:\work\_UUP\temp\R055_OP33_ShortRuntime_v2\BlueLite_Work\Package'
$root='C:\work\_UUP\temp\R055_OP38'
$dest=Join-Path $root 'Package'
$delivery='C:\work\_UUP\R055_PREMAX_Universal_26300x_OP38_v1'
$zip=Join-Path $delivery 'BlueLite_PRE_MAX_26300x_R055_OP38_v1.zip'
function Digest($p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function AssertDigest($p,$h){if((Digest $p) -cne $h){throw "ASSEMBLE_SHA $p"}}
function NewText($p,$v){[IO.File]::WriteAllText($p,$v,[Text.UTF8Encoding]::new($false))}
function GetManifest($p){
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 @(foreach($line in [IO.File]::ReadAllLines($p)){
  if($line -notmatch '^([A-F0-9]{64}) \*([A-Za-z0-9_./-]+)$'){throw 'ASSEMBLE_MANIFEST'}
  $h=$Matches[1];$n=$Matches[2]
  if($n.StartsWith('/') -or $n.Contains('..') -or !$seen.Add($n)){throw 'ASSEMBLE_MANIFEST_NAME'}
  [pscustomobject]@{Relative=$n;SHA256=$h}
 })
}
function ReplaceOne([string]$text,[string]$old,[string]$new){
 if([regex]::Matches($text,[regex]::Escape($old)).Count -ne 1){throw "ASSEMBLE_ANCHOR $old"}
 $text.Replace($old,$new)
}
function RewriteManifest($dir,$path,$names){
 $v=@(foreach($n in @($names|Sort-Object)){(Digest (Join-Path $dir $n))+' *'+$n})
 NewText $path (($v -join [Environment]::NewLine)+[Environment]::NewLine)
}
if((Test-Path -LiteralPath $dest) -or (Test-Path -LiteralPath $delivery)){throw 'ASSEMBLE_DEST_EXISTS'}
AssertDigest (Join-Path $base 'SHA256SUMS.txt') '7C454317F98843ECDA468E077B4B75DD424AD94FA879E6F0C1DC5A3D78E3ED82'
AssertDigest (Join-Path $base 'Engine\BlueLite_Package_SHA256.txt') '5FAD26283FF96BEAC0E720FB48A5B2E0BD0FC4FC831635D28B9E789A24F57764'
$outer=GetManifest (Join-Path $base 'SHA256SUMS.txt')
$inner=GetManifest (Join-Path $base 'Engine\BlueLite_Package_SHA256.txt')
if($outer.Count -ne 54 -or $inner.Count -ne 51){throw 'ASSEMBLE_BASE_COUNTS'}
foreach($m in $outer){AssertDigest (Join-Path $base $m.Relative) $m.SHA256}
foreach($m in $inner){AssertDigest (Join-Path $base ('Engine/'+$m.Relative)) $m.SHA256}
$modules=@(
 @{Name='BlueLite_SourceBinding_R055_OP35B1_v1.ps1';Dir='C:\work\_UUP\temp\R055_OP36\Modules';SHA='B004A62E444712AF86C54E3E4F964D0057DC863DBF0DE44E06C2B427FF8E8AB3'},
 @{Name='BlueLite_AppxStageGate_R055_OP34_v2.ps1';Dir='C:\work\_UUP\temp\R055_OP36\Modules';SHA='7B2DA07567C804735295B1508499561B1666D22A2F2ED5FA3CFC7028B2A934C7'},
 @{Name='BlueLite_RunSourceReceipt_R055_OP36_v1.ps1';Dir='C:\work\_UUP\temp\R055_OP36\Modules';SHA='DA6E9D472C265C698BEC9E83F0CFE297A18D9B6F097AFFEB5A60DD21ED35A379'},
 @{Name='BlueLite_CompletePayloadReceipt_R055_OP37_v1.ps1';Dir='C:\work\_UUP\temp\R055_OP37\Modules';SHA='C9E28EE5D141EB26E365AE5FA781BF71EA9BDADF3D18FCCE63A083C2039E3168'},
 @{Name='BlueLite_OP38_SourceGate_v1.ps1';Dir=(Join-Path $root 'Modules');SHA='85C0F4884C8736822D0EE79D60E044250AF4F38327C5178CBD01F110A27F2A7B'},
 @{Name='BlueLite_OP38_NativeGate_v1.ps1';Dir=(Join-Path $root 'Modules');SHA='5B7A9D0AC24E973E3E0ED55BA08C2C10254C16DEE0EF5DD23E98D07BA8E929D9'},
 @{Name='BlueLite_OP38_PatchEarlyGate_v1.ps1';Dir=(Join-Path $root 'Modules');SHA='787CB818B67C56CA5AB8E55D7C43DF9719EA07DE1AAC76F6FB2D66D07EE0CE1F'}
)
foreach($m in $modules){AssertDigest (Join-Path $m.Dir $m.Name) $m.SHA}
$null=New-Item -ItemType Directory -Path $dest
foreach($m in $outer){
 $a=Join-Path $base $m.Relative;$b=Join-Path $dest $m.Relative
 $null=[IO.Directory]::CreateDirectory((Split-Path $b -Parent))
 [IO.File]::Copy($a,$b,$false)
}
foreach($m in $modules){[IO.File]::Copy((Join-Path $m.Dir $m.Name),(Join-Path $dest ('Engine\BlueLite\'+$m.Name)),$false)}
$controller=Join-Path $dest 'Engine\BlueLite_OP46_BuildController_v1.ps1'
$v=[IO.File]::ReadAllText($controller)
$v=ReplaceOne $v '$cacheEnvNames=@(' '$cacheEnvNames=@('
$v=ReplaceOne $v '$cacheEnvNames=@(' '$cacheEnvNames=@(''BL38_ARCHIVE'','
$v=ReplaceOne $v '$env:BLUELITE_OP46_SOURCE_VENDOR_SHA256=$proof.OriginalArchiveSHA256' ('$env:BLUELITE_OP46_SOURCE_VENDOR_SHA256=$proof.OriginalArchiveSHA256'+[Environment]::NewLine+' $env:BL38_ARCHIVE=$proof.OriginalArchive')
NewText $controller $v
$launcher=Join-Path $dest 'Engine\BlueLite\BlueLite_UUP.cmd'
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
$v=$enc.GetString([IO.File]::ReadAllBytes($launcher))
$nl=if($v.Contains([string][char]13+[string][char]10)){[string][char]13+[string][char]10}else{[string][char]10}
$anchor='>".\%LOG%\ConvertStart.marker" echo BlueLite v1.0 conversion started %DATE% %TIME%'
$hook=@'
rem OP38 executable current-stage source and converter gate
if not defined BL38_ARCHIVE goto :FAIL
if not defined BLUELITE_OP46_SOURCE_VENDOR_SHA256 goto :FAIL
if not defined BLUELITE_OP29_PS7 goto :FAIL
set "BL38_PARENT_SHA="
set "BL38_SORTED_SHA="
set "BL38_PRE_SHA="
set "BL38_FAIL="
set "BL38_EARLY_OK="
"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "%BL%\BlueLite_OP38_SourceGate_v1.ps1" -Mode Parent -Root "%CD%" -Archive "%BL38_ARCHIVE%" -ArchiveSHA "%BLUELITE_OP46_SOURCE_VENDOR_SHA256%"
if errorlevel 1 goto :FAIL
set /p BL38_PARENT_SHA=<".\%LOG%\OP38.Parent.sha256"
if not defined BL38_PARENT_SHA goto :FAIL
"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "%BL%\BlueLite_OP38_PatchEarlyGate_v1.ps1" -ConverterPath "%CD%\convert-UUP.cmd"
if errorlevel 1 goto :FAIL
'@
$hook=($hook -split '\r?\n') -join $nl
$v=ReplaceOne $v $anchor ($hook+$nl+$anchor)
[IO.File]::WriteAllBytes($launcher,$enc.GetBytes($v))
$readme=@'
# BlueLite PRE_MAX 26300.x R055 OP38 v1 — executable development candidate

Source-only package QA; native Build/ISO, active mounted-image proof, discard and first boot NOT_RUN.
This is not a release ZIP. Do not infer native certification from a PlanBuild PASS.

Use a fresh short local directory below C:\work, no spaces. Supply untouched original UUPdump ZIP and its required original source metadata as in the previous OP33 package.
The existing PRE_MAX.cmd --inspect and --plan-build routes are retained. Only after separate operator approval and native lifecycle review should --build be run locally through the existing authorized route.

OP38 adds current-stage parent SHA1/SHA256 receipt, physical sorted Apps/manifest gate, WIM pre-target/index observation, exact early provisioned identity checks, scoped discard candidate and sticky failure propagation. Existing final-WIM policy and native WinRE/boot path are retained. The legacy vendor host mitigation workaround is not invoked in the candidate; compatibility is unproven. No host-security changes are authorized. Remaining stock boot/remount/cleanup and native API object semantics require actual controlled native proof. Unknown converter anchor topology fails closed; universal support is not certified.
'@
NewText (Join-Path $dest 'README_OP38.md') $readme
$innerNames=@($inner.Relative)+@($modules|ForEach-Object{'BlueLite/'+$_.Name})
$outerNames=@($outer.Relative)+@($modules|ForEach-Object{'Engine/BlueLite/'+$_.Name})+@('README_OP38.md')
RewriteManifest (Join-Path $dest 'Engine') (Join-Path $dest 'Engine\BlueLite_Package_SHA256.txt') $innerNames
RewriteManifest $dest (Join-Path $dest 'SHA256SUMS.txt') $outerNames
$ast=0
foreach($f in Get-ChildItem -LiteralPath $dest -Recurse -File -Filter '*.ps1'){
 $tokens=$null;$errors=$null;$null=[System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$tokens,[ref]$errors)
 if($errors.Count){throw "ASSEMBLE_AST $($f.FullName)"};$ast++
}
$null=New-Item -ItemType Directory -Path $delivery
[IO.Compression.ZipFile]::CreateFromDirectory($dest,$zip,[IO.Compression.CompressionLevel]::Optimal,$false)
$receipt=[ordered]@{Status='ASSEMBLED_EXECUTABLE_CANDIDATE_NATIVE_NOT_RUN';PID=$PID;Package=$dest;Zip=$zip;ZipSHA=(Digest $zip);ZipBytes=(Get-Item -LiteralPath $zip).Length;InnerCount=$innerNames.Count;OuterCount=$outerNames.Count;AST=$ast;InnerSHA=(Digest (Join-Path $dest 'Engine\BlueLite_Package_SHA256.txt'));OuterSHA=(Digest (Join-Path $dest 'SHA256SUMS.txt'));ControllerSHA=(Digest $controller);LauncherSHA=(Digest $launcher);BaseOuterSHA=(Digest (Join-Path $base 'SHA256SUMS.txt'));BaseInnerSHA=(Digest (Join-Path $base 'Engine\BlueLite_Package_SHA256.txt'));NativeBuild='NOT_RUN'}
$out=Join-Path $root 'BlueLite_Logs\Package01.json'
$f=[IO.File]::Open($out,[IO.FileMode]::CreateNew)
try{$b=[Text.Encoding]::UTF8.GetBytes(($receipt|ConvertTo-Json));$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
$receipt|ConvertTo-Json
Write-Output ('RECEIPT='+(Digest $out))
