# Package assembly only. Native converter and WIM operations NOT_RUN.
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$base='C:\work\_UUP\temp\R055_OP38\Package'
$root='C:\work\_UUP\temp\R055_OP44'
$dest=Join-Path $root 'Package_v2'
$delivery='C:\work\_UUP\R055_PREMAX_26300x_OP44_Guarded_v2'
$zip=Join-Path $delivery 'BlueLite_PRE_MAX_26300x_R055_OP44_Guarded_v2.zip'
function SHA($p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function Pin($p,$h){if((SHA $p) -cne $h){throw "A44_PIN $p"}}
function WriteText($p,$s){[IO.File]::WriteAllText($p,$s,[Text.UTF8Encoding]::new($false))}
function Manifest($p){
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 @(foreach($line in [IO.File]::ReadAllLines($p)){
  if($line -notmatch '^([A-F0-9]{64}) \*([A-Za-z0-9_./-]+)$'){throw 'A44_MANIFEST'}
  $h=$Matches[1];$n=$Matches[2]
  if($n.StartsWith('/') -or $n.Contains('..') -or !$seen.Add($n)){throw 'A44_NAME'}
  [pscustomobject]@{Relative=$n;SHA=$h}
 })
}
function One([string]$s,[string]$old,[string]$new){if([regex]::Matches($s,[regex]::Escape($old)).Count -ne 1){throw "A44_ANCHOR $old"};$s.Replace($old,$new)}
function RewriteManifest($dir,$path,$names){
 $v=@(foreach($n in @($names|Sort-Object)){(SHA (Join-Path $dir $n))+' *'+$n})
 WriteText $path (($v -join [Environment]::NewLine)+[Environment]::NewLine)
}
if((Test-Path -LiteralPath $dest) -or (Test-Path -LiteralPath $delivery)){throw 'A44_EXISTS'}
Pin (Join-Path $base 'SHA256SUMS.txt') '71F6F62903876EAD29192CC86FB6B6D074D8507E9F4810A13B57E6734899EEE8'
Pin (Join-Path $base 'Engine\BlueLite_Package_SHA256.txt') 'CFF79D1DC9EFC2D9E3AAD43FA10AE4D6B1387BE0C15B4A0A3D2C205E08122662'
$outer=Manifest (Join-Path $base 'SHA256SUMS.txt');$inner=Manifest (Join-Path $base 'Engine\BlueLite_Package_SHA256.txt')
if($outer.Count -ne 62 -or $inner.Count -ne 58){throw 'A44_COUNTS'}
foreach($m in $outer){Pin (Join-Path $base $m.Relative) $m.SHA}
foreach($m in $inner){Pin (Join-Path $base ('Engine/'+$m.Relative)) $m.SHA}
$op43='C:\work\_UUP\temp\R055_OP43'
$files=@(
 @{Source=(Join-Path $op43 'Modules\BlueLite_OP43_TransitionContract_v2.ps1');Relative='Engine/BlueLite/BlueLite_OP43_TransitionContract_v2.ps1';SHA='28D3477D593CBC834A9B133A748F4421A4155978C0FB43457855FF44C3B16D4F'},
 @{Source=(Join-Path $op43 'Modules\BlueLite_OP43_NativeObservation_v2.ps1');Relative='Engine/BlueLite/BlueLite_OP43_NativeObservation_v2.ps1';SHA='71DEF55A101F4D6F81D09523E50009AA38CFA7F10E91AE7B0BF6EB3F20416540'},
 @{Source=(Join-Path $op43 'Modules\BlueLite_OP43_InstallProducer_v3.ps1');Relative='Engine/BlueLite/BlueLite_OP43_InstallProducer_v3.ps1';SHA='659C2266F1351FC2D1E9C8581EE61267921DDD0423029679926D693AB6856B48'},
 @{Source=(Join-Path $op43 'Modules\BlueLite_OP43_ReceiptCoordinator_v2.ps1');Relative='Engine/BlueLite/BlueLite_OP43_ReceiptCoordinator_v2.ps1';SHA='0FA237B12B2675BE0682D774FC466C7EE1405C89D1579441C721D2B4D55F19E0'},
 @{Source=(Join-Path $op43 'Draft\BlueLite_PreDebloatWim.OP43-guarded-v2.ps1');Relative='Engine/BlueLite/BlueLite_PreDebloatWim.OP43-guarded.ps1';SHA='406F8C96381FC8E3188C553147B5294AF07D27C7871FF871140C486BB8E599F1'},
 @{Source=(Join-Path $root 'Modules\BlueLite_OP44_ContextPatcher_v1.ps1');Relative='Engine/BlueLite/BlueLite_OP44_ContextPatcher_v1.ps1';SHA='88572E845602516A266D414DF45EFBC7DA9A84C6E20A9016142054EB99ADB2C2'},
 @{Source=(Join-Path $root 'Modules\BlueLite_OP44_ContextDelta_v1.json');Relative='Engine/BlueLite/BlueLite_OP44_ContextDelta_v1.json';SHA='EC7F0CE1C795ADB663E9ED33FAB56D9DBB84FA7D3BD630A5F4FF10DC7D3AF262'},
 @{Source=(Join-Path $root 'Modules\BlueLite_OP44_PreviewConverter_v1.ps1');Relative='PreviewConverter.ps1';SHA='3DCCEBB944BE6C69B08EFB987553512D69EA0103D100873E9FF5B681E75F3128'}
)
foreach($f in $files){Pin $f.Source $f.SHA}
[void][IO.Directory]::CreateDirectory($dest)
foreach($m in $outer){
 if($m.Relative -ceq 'README_OP38.md'){continue}
 $b=Join-Path $dest $m.Relative
 [void][IO.Directory]::CreateDirectory((Split-Path $b -Parent));[IO.File]::Copy((Join-Path $base $m.Relative),$b,$false)
}
foreach($f in $files){[IO.File]::Copy($f.Source,(Join-Path $dest $f.Relative),$false)}
$lf=[string][char]10;$nl=[string][char]13+$lf
$run=Join-Path $dest 'Run.ps1'
$v=[IO.File]::ReadAllText($run).Replace($nl,$lf)
$old=@('  if ($Mode -eq ''Build'') {','   $options.AllowImageMutation=$true','   $options.OperatorBuildConsent=''I_AUTHORIZE_OFFLINE_IMAGE_BUILD_FOR_SELECTED_ORIGINAL_UUP''','  }') -join $lf
$v=One $v $old '  if ($Mode -eq ''Build'') {throw ''OP44_BUILD_HOLD_NATIVE_VALIDATION_REQUIRED''}'
$v=One $v 'ImageAuthorizedInThisMode=($Mode -eq ''Build'')' 'ImageAuthorizedInThisMode=$false'
WriteText $run ($v.Replace($lf,$nl))
$ctrl=Join-Path $dest 'Engine\BlueLite_OP46_BuildController_v1.ps1'
$v=[IO.File]::ReadAllText($ctrl).Replace($nl,$lf)
$v=One $v ($lf+' if($Mode -eq ''Build''){'+$lf) ($lf+' if($Mode -eq ''Build''){'+$lf+'  Need ($false) ''OP44_BUILD_HOLD_NATIVE_VALIDATION_REQUIRED'''+$lf)
$v=One $v 'SEPARATELY_APPROVE_AND_RUN_NATIVE_ELEVATED_ORIGINAL_VENDOR_BUILD_ONLY_WITH_IMAGE_AUTH' 'OP44_GUARDED_SOURCE_PREVIEW_AND_REVIEW_BEFORE_NATIVE_VALIDATION'
WriteText $ctrl ($v.Replace($lf,$nl))
$bl=Join-Path $dest 'Engine\BlueLite'
$stock=Join-Path $bl 'BlueLite_PatchConverter.ps1'
$v=[IO.File]::ReadAllText($stock).Replace($nl,$lf)
$v=One $v '    $enc = [Text.Encoding]::GetEncoding(1252)' ('    if ($PSVersionTable.PSEdition -eq ''Core'') { [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance) }'+$lf+'    $enc = [Text.Encoding]::GetEncoding(1252)')
WriteText $stock ($v.Replace($lf,$nl))
$launcher=Join-Path $bl 'BlueLite_UUP.cmd'
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
$v=$enc.GetString([IO.File]::ReadAllBytes($launcher)).Replace($nl,$lf)
$start=$v.IndexOf('rem OP38 executable current-stage source and converter gate',[StringComparison]::Ordinal)
$end=$v.IndexOf('call :COLLECT_LOGS',$start,[StringComparison]::Ordinal)
if($start -lt 0 -or $end -le $start){throw 'A44_LAUNCHER_ANCHOR'}
$hook=@(
 'rem OP44 guarded source preview; native converter dispatch deliberately unavailable.'
 'if not defined BLUELITE_OP29_PS7 goto :FAIL'
 '"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "%BL%\BlueLite_OP44_ContextPatcher_v1.ps1" -InputPath "%CD%\convert-UUP.cmd" -OutputPath "%CD%\convert-UUP.OP44-preview.cmd"'
 'if errorlevel 1 goto :FAIL'
 'echo [HOLD] Guarded source preview created; native image validation is not approved.'
 'exit /b 74'
 ''
) -join $lf
$v=$v.Substring(0,$start)+$hook+$v.Substring($end)
if($v -match 'call "\.\\convert-UUP.cmd"|BlueLite_OP38_PatchEarlyGate_v1.ps1'){throw 'A44_OLD_NATIVE_ROUTE'}
[IO.File]::WriteAllBytes($launcher,$enc.GetBytes($v.Replace($lf,$nl)))
$readme=@'
# BlueLite PRE_MAX 26300.x — R055 OP44 guarded development package

Supported now: PRE_MAX.cmd --inspect and --plan-build with the genuine selected UUPdump original and original metadata, and source-only PreviewConverter.ps1 -PristineConverter <path-to-original-convert-UUP.cmd> -OutputDirectory <new-short-folder-under-C:\work>.
Use PowerShell 7.5+ and simple local paths. Preview operates on a new copy, preserves the original and produces a deliberately non-executable converter draft (exit 74).
Build is explicitly HOLD in public and controller entrypoints. Do not execute the preview or final hook. Actual native lifecycle, ownership, rollback, ISO and boot not validated. This ZIP is not a runnable PRE_MAX image-build release.
OP43 modules and exact referenced guarded final hook are staged; contextual patcher checks 43 ordered unique source contexts instead of selecting by build or revision. Unknown/changed topology fails closed; one actual converter topology has been proven, not all revisions. Existing dependency and original UUP selection/renewal logic retained. Native build requires separate reviewed integration and operator validation.
'@
WriteText (Join-Path $dest 'README_OP44.md') $readme
$innerNames=@($inner.Relative)+@($files|Where-Object{$_.Relative.StartsWith('Engine/')}|ForEach-Object{$_.Relative.Substring(7)})
$outerNames=@($outer.Relative|Where-Object{$_ -cne 'README_OP38.md'})+@($files.Relative)+@('README_OP44.md')
RewriteManifest (Join-Path $dest 'Engine') (Join-Path $dest 'Engine\BlueLite_Package_SHA256.txt') $innerNames
RewriteManifest $dest (Join-Path $dest 'SHA256SUMS.txt') $outerNames
$ast=0
foreach($f in Get-ChildItem -LiteralPath $dest -Recurse -File -Filter '*.ps1'){
 $t=$null;$e=$null;$null=[System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$t,[ref]$e)
 if($e.Count){throw "A44_AST $($f.FullName): $e"};$ast++
}
[void][IO.Directory]::CreateDirectory($delivery)
[IO.Compression.ZipFile]::CreateFromDirectory($dest,$zip,[IO.Compression.CompressionLevel]::Optimal,$false)
$j=[ordered]@{Status='GUARDED_DEVELOPMENT_PACKAGE_NATIVE_BUILD_HOLD';PID=$PID;Package=$dest;Zip=$zip;ZipSHA=(SHA $zip);ZipBytes=(Get-Item -LiteralPath $zip).Length;InnerCount=$innerNames.Count;OuterCount=$outerNames.Count;AST=$ast;InnerSHA=(SHA (Join-Path $dest 'Engine\BlueLite_Package_SHA256.txt'));OuterSHA=(SHA (Join-Path $dest 'SHA256SUMS.txt'));NativeBuild='NOT_RUN';BuildAllowed=$false}
$o=Join-Path $root 'BlueLite_Logs\Package02.json'
$f=[IO.File]::Open($o,[IO.FileMode]::CreateNew);try{$b=[Text.Encoding]::UTF8.GetBytes(($j|ConvertTo-Json));$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
$j|ConvertTo-Json;Write-Output ('RECEIPT='+(SHA $o))
