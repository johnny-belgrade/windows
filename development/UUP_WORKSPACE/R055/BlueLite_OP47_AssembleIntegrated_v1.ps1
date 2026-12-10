# Assemble a new guarded source-readiness package; no converter or native image execution.
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$base='C:\work\_UUP\temp\R055_OP44\Package_v2'
$root='C:\work\_UUP\temp\R055_OP47'
$dest=Join-Path $root 'Package_v1'
$delivery='C:\work\_UUP\R055_PREMAX_26300x_OP47_Guarded_v1'
$zip=Join-Path $delivery 'BlueLite_PRE_MAX_26300x_R055_OP47_Guarded_v1.zip'
function SHA($p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function Pin($p,$h){if((SHA $p) -cne $h){throw "A47_PIN $p"}}
function WriteText($p,$s){[IO.File]::WriteAllText($p,$s,[Text.UTF8Encoding]::new($false))}
function Manifest($p){
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 @(foreach($line in [IO.File]::ReadAllLines($p)){
  if($line -notmatch '^([A-F0-9]{64}) \*([A-Za-z0-9_./-]+)$'){throw 'A47_MANIFEST'}
  $h=$Matches[1];$n=$Matches[2]
  if($n.StartsWith('/') -or $n.Contains('..') -or !$seen.Add($n)){throw 'A47_NAME'}
  [pscustomobject]@{Relative=$n;SHA=$h}
 })
}
function One([string]$s,[string]$old,[string]$new){if([regex]::Matches($s,[regex]::Escape($old)).Count -ne 1){throw "A47_ANCHOR $old"};$s.Replace($old,$new)}
function RewriteManifest($dir,$path,$names){
 $v=@(foreach($n in @($names|Sort-Object)){(SHA (Join-Path $dir $n))+' *'+$n})
 WriteText $path (($v -join [Environment]::NewLine)+[Environment]::NewLine)
}
if((Test-Path -LiteralPath $dest) -or (Test-Path -LiteralPath $delivery)){throw 'A47_EXISTS'}
Pin (Join-Path $base 'SHA256SUMS.txt') '4C251FB74D8A44FBF3C0F959FFEED87A8DC65F73C05FBF32B7E85959E619BB50'
Pin (Join-Path $base 'Engine\BlueLite_Package_SHA256.txt') '8AAF8D402EEC3590F0B59C545A7D60504C3D9AF9E4B88819DEB872435F0795C3'
$outer=Manifest (Join-Path $base 'SHA256SUMS.txt');$inner=Manifest (Join-Path $base 'Engine\BlueLite_Package_SHA256.txt')
if($outer.Count -ne 70 -or $inner.Count -ne 65){throw 'A47_COUNTS'}
foreach($m in $outer){Pin (Join-Path $base $m.Relative) $m.SHA}
foreach($m in $inner){Pin (Join-Path $base ('Engine/'+$m.Relative)) $m.SHA}
$files=@(
 @{Source='C:\work\_UUP\temp\R055_OP45\Modules\BlueLite_OP45_RuntimeOverlay_v2.ps1';Name='BlueLite_OP45_RuntimeOverlay_v2.ps1';SHA='B4F8A071924A9CC9464A2FEC6F027D4634DAFD2C6C9D0FFC92E55E6F9B0F4EB5'},
 @{Source='C:\work\_UUP\temp\R055_OP46\Modules\BlueLite_OP46_CbsSourceOverlay_v1.ps1';Name='BlueLite_OP46_CbsSourceOverlay_v1.ps1';SHA='0B5456D114D204A73B8A0A8884C071CDC5BB689355811E3E6CA75B64AAE47921'},
 @{Source='C:\work\_UUP\temp\R055_OP46\Modules\BlueLite_OP46_DispatchContract_v5.ps1';Name='BlueLite_OP46_DispatchContract_v5.ps1';SHA='6CB3666D51B40CA5CE93B3CECACDD63DAD742A682130AE7B68D033B5266AD734'},
 @{Source=(Join-Path $root 'Modules\BlueLite_OP47_PrepareDispatch_v1.ps1');Name='BlueLite_OP47_PrepareDispatch_v1.ps1';SHA='CAEBBABFC23CB7226AC27A1E6B44696FCF8F48DB2C703E78429FCD49ED29CF6B'}
)
foreach($f in $files){Pin $f.Source $f.SHA}
[void][IO.Directory]::CreateDirectory($dest)
foreach($m in $outer){
 if($m.Relative -ceq 'README_OP44.md'){continue}
 $b=Join-Path $dest $m.Relative
 [void][IO.Directory]::CreateDirectory((Split-Path $b -Parent));[IO.File]::Copy((Join-Path $base $m.Relative),$b,$false)
}
$bl=Join-Path $dest 'Engine\BlueLite'
foreach($f in $files){[IO.File]::Copy($f.Source,(Join-Path $bl $f.Name),$false)}
$lf=[string][char]10;$nl=[string][char]13+$lf
$launcher=Join-Path $bl 'BlueLite_UUP.cmd'
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
$v=$enc.GetString([IO.File]::ReadAllBytes($launcher)).Replace($nl,$lf)
$start=$v.IndexOf('rem OP44 guarded source preview; native converter dispatch deliberately unavailable.',[StringComparison]::Ordinal)
$end=$v.IndexOf($lf+':DOWNLOAD_COMPLETE',$start,[StringComparison]::Ordinal)
if($start -lt 0 -or $end -le $start -or [regex]::Matches($v,'(?m)^:DOWNLOAD_COMPLETE$').Count -ne 1){throw 'A47_LAUNCHER_ANCHOR'}
$hook=@(
 'rem OP47 integrated source preparation; native dispatch deliberately unavailable.'
 'if not defined BLUELITE_OP29_PS7 goto :FAIL'
 'if not defined BL38_ARCHIVE goto :FAIL'
 'if not defined BLUELITE_OP46_SOURCE_VENDOR_SHA256 goto :FAIL'
 '"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "%BL%\BlueLite_OP47_PrepareDispatch_v1.ps1" -Mode Ready -Stage "%CD%" -ArchivePath "%BL38_ARCHIVE%" -ArchiveSHA256 "%BLUELITE_OP46_SOURCE_VENDOR_SHA256%" -ExpectedUUID "%UUP_ID%" -ExpectedBuild "%UUP_BUILD%"'
 'if errorlevel 1 goto :FAIL'
 'echo [HOLD] Prepared source readiness receipt created; native validation is not authorized.'
 'exit /b 74'
 ''
) -join $lf
$v=$v.Substring(0,$start)+$hook+$v.Substring($end)
if($v -match 'call "\.\\convert-UUP.cmd"|BlueLite_OP38_PatchEarlyGate_v1.ps1|BlueLite v1\.0 Custom UUP completed successfully' -or [regex]::Matches($v,'BlueLite_OP47_PrepareDispatch_v1\.ps1').Count -ne 1){throw 'A47_NATIVE_OR_DEAD_ROUTE'}
[IO.File]::WriteAllBytes($launcher,$enc.GetBytes($v.Replace($lf,$nl)))
$ctrl=Join-Path $dest 'Engine\BlueLite_OP46_BuildController_v1.ps1'
$v=[IO.File]::ReadAllText($ctrl)
$v=One $v 'UNMODIFIED_PREMAX_V7_BUILDER_AUTHORIZED_ONLY_IN_BUILD_MODE' 'OP47_GUARDED_SOURCE_PREPARATION_NATIVE_NOT_AUTHORIZED'
$v=One $v 'PENDING_REAL_ORIGINAL_CONVERTER_BUILD' 'OP47_NATIVE_DISPATCH_HOLD'
$v=One $v 'OP44_GUARDED_SOURCE_PREVIEW_AND_REVIEW_BEFORE_NATIVE_VALIDATION' 'OP47_INTEGRATED_SOURCE_PREPARATION_AND_NATIVE_REVIEW_REQUIRED'
if(!$v.Contains('OP44_BUILD_HOLD_NATIVE_VALIDATION_REQUIRED')){throw 'A47_CONTROLLER_HOLD'}
WriteText $ctrl $v
$preview=Join-Path $dest 'PreviewConverter.ps1'
$v=[IO.File]::ReadAllText($preview).Replace($nl,$lf)
$at=$v.IndexOf('$preview=Join-Path $root ''convert-UUP.OP44-preview.cmd''',[StringComparison]::Ordinal)
if($at -lt 0){throw 'A47_PREVIEW_ANCHOR'}
$tail=@'
$moduleRoot=Join-Path $root 'BlueLite'
[void][IO.Directory]::CreateDirectory($moduleRoot)
[void][IO.Directory]::CreateDirectory((Join-Path $root 'BlueLite_Logs'))
$names=@('BlueLite_OP44_ContextPatcher_v1.ps1','BlueLite_OP44_ContextDelta_v1.json','BlueLite_OP45_RuntimeOverlay_v2.ps1','BlueLite_OP46_CbsSourceOverlay_v1.ps1','BlueLite_OP46_DispatchContract_v5.ps1','BlueLite_OP38_SourceGate_v1.ps1','BlueLite_SourceBinding_R055_OP35B1_v1.ps1','BlueLite_AppxStageGate_R055_OP34_v2.ps1','BlueLite_RunSourceReceipt_R055_OP36_v1.ps1','BlueLite_CompletePayloadReceipt_R055_OP37_v1.ps1','BlueLite_OP47_PrepareDispatch_v1.ps1')
foreach($n in $names){[IO.File]::Copy((Join-Path $bl $n),(Join-Path $moduleRoot $n),$false)}
$prepare=Join-Path $moduleRoot 'BlueLite_OP47_PrepareDispatch_v1.ps1'
if((Get-FileHash -LiteralPath $prepare).Hash -cne 'CAEBBABFC23CB7226AC27A1E6B44696FCF8F48DB2C703E78429FCD49ED29CF6B'){throw 'P47_PREPARE_PIN'}
$v=& $prepare -Mode Preview -Stage $root
if((Get-FileHash -LiteralPath $src).Hash -cne $srcSHA -or (Get-FileHash -LiteralPath ($copy+'.prebluelite-v1.bak')).Hash -cne $srcSHA -or $v.RunAllowed -or $v.Status -cne 'PASS_SOURCE_PREPARATION_ONLY'){throw 'P47_SOURCE_CHANGED'}
$receipt=[ordered]@{Schema='BlueLite.OP47.Preview.v1';Status='PASS_GUARDED_SOURCE_PREVIEW';PID=$PID;PristineSHA=$srcSHA;OrdinarySHA=(Get-FileHash -LiteralPath $copy).Hash;PreviewSHA=$v.GuardedSHA;Preview=(Join-Path $root 'convert-UUP.OP46-cbs-v1.cmd');PreparedReceipt=$v.Receipt;PreparedSHA=$v.ReceiptSHA;NativeConverter='NOT_RUN';RunAllowed=$false}
$b=[Text.UTF8Encoding]::new($false).GetBytes(($receipt|ConvertTo-Json))
$f=[IO.File]::Open((Join-Path $root 'Preview.json'),[IO.FileMode]::CreateNew)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]$receipt
'@
WriteText $preview ($v.Substring(0,$at)+$tail+$lf)
$readme=@'
# BlueLite PRE_MAX 26300.x - R055 OP47 integrated guarded development package

Supported: PRE_MAX.cmd --inspect and --plan-build with genuine selected UUPdump original and metadata; source-only PreviewConverter.ps1 -PristineConverter <path-to-original-convert-UUP.cmd> -OutputDirectory <new-short-folder-under-C:\work>.
Use PowerShell 7.5+ and simple local paths. Preview creates an exact source-derived guarded converter and OP47.Prepared.json/sha256 after three checked transforms, retaining the original and pristine backup.
The engine launcher source is wired after actual source closure, D4, precut and SHA1 gates to the unified PrepareDispatch Ready path (fresh Parent and OP46 v5). It exits HOLD 74, never starts native conversion. Actual integrated Ready positive is not yet demonstrated; standalone OP46 v5 positive is independently proved. Public and controller Build remain explicitly HOLD. Do not execute guarded converter or final hook. This ZIP is NOT a runnable image-build release.
Native alias/mount ownership, caller/canonical converter promotion, actual CBS conditional branches and nonzero LCU semantics, final WIM and ISO/boot require separate review and approved ordinary owner-local validation. Existing dependency and original source/cache renewal logic retained. Unknown converter topology fails closed.
'@
WriteText (Join-Path $dest 'README_OP47.md') $readme
$innerNames=@($inner.Relative)+@($files|ForEach-Object{'BlueLite/'+$_.Name})
$outerNames=@($outer.Relative|Where-Object{$_ -cne 'README_OP44.md'})+@($files|ForEach-Object{'Engine/BlueLite/'+$_.Name})+@('README_OP47.md')
RewriteManifest (Join-Path $dest 'Engine') (Join-Path $dest 'Engine\BlueLite_Package_SHA256.txt') $innerNames
RewriteManifest $dest (Join-Path $dest 'SHA256SUMS.txt') $outerNames
$ast=0
foreach($f in Get-ChildItem -LiteralPath $dest -Recurse -File -Filter '*.ps1'){
 $t=$null;$e=$null;$null=[System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$t,[ref]$e)
 if($e.Count){throw "A47_AST $($f.FullName): $e"};$ast++
}
[void][IO.Directory]::CreateDirectory($delivery)
[IO.Compression.ZipFile]::CreateFromDirectory($dest,$zip,[IO.Compression.CompressionLevel]::Optimal,$false)
$j=[ordered]@{Status='GUARDED_INTEGRATED_SOURCE_PACKAGE_NATIVE_HOLD';PID=$PID;Package=$dest;Zip=$zip;ZipSHA=(SHA $zip);ZipBytes=(Get-Item -LiteralPath $zip).Length;InnerCount=$innerNames.Count;OuterCount=$outerNames.Count;AST=$ast;InnerSHA=(SHA (Join-Path $dest 'Engine\BlueLite_Package_SHA256.txt'));OuterSHA=(SHA (Join-Path $dest 'SHA256SUMS.txt'));NativeBuild='NOT_RUN';BuildAllowed=$false}
$o=Join-Path $root 'BlueLite_Logs\Package01.json'
$f=[IO.File]::Open($o,[IO.FileMode]::CreateNew);try{$b=[Text.Encoding]::UTF8.GetBytes(($j|ConvertTo-Json));$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
$j|ConvertTo-Json;Write-Output ('RECEIPT='+(SHA $o))
