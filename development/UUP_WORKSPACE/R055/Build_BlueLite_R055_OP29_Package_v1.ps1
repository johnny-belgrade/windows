# Create new complete PRE_MAX package from immutable OP27_v2; no runtime execution.
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=$PSScriptRoot
$work=Join-Path $root 'BlueLite_Work'
$pkg=Join-Path $work 'Package'
$logs=Join-Path $root 'BlueLite_Logs'
$zipOut=Join-Path $work 'BlueLite_PRE_MAX_26300x_R055_OP29_v1.zip'
$receipt=Join-Path $logs 'PackageBuild.json'
$parent='C:\work\_UUP\R055_PREMAX_Universal_26300x_OP27_v2\BlueLite_PRE_MAX_26300x_R055_OP27_v2.zip'
$parentSHA='F87B5A20430ED4C59D3649C0A9C4DA32699214EEDDD265409CEB2B720DA9FCE9'
$helper=Join-Path $root 'Sources\BlueLite_OP46_CacheSeed_v5.ps1'
$helperSHA='CBC2215B5EF0C1F1B5438E13CDF85D152E858DD52A52FC73FDDA916B11BA1E8F'
$enc=[Text.UTF8Encoding]::new($false)
function SHA([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function Need([bool]$ok,[string]$why){if(!$ok){throw $why}}
function TestAst([string]$p){$t=$null;$e=$null;$null=[System.Management.Automation.Language.Parser]::ParseFile($p,[ref]$t,[ref]$e);Need ($e.Count -eq 0) ("AST_ERROR "+$p)}
function Members([string]$dir){
 $m=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($f in Get-ChildItem -LiteralPath $dir -Recurse -File -Force){
  $rel=[IO.Path]::GetRelativePath($dir,$f.FullName).Replace('\','/')
  Need (($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0 -and $rel -match '^[A-Za-z0-9_./-]+$' -and !$rel.Contains('..') -and $m.TryAdd($rel,(SHA $f.FullName))) 'UNSAFE_MEMBER'
 }
 return $m
}
function CheckManifest([string]$dir,[string]$name,[int]$count){
 $m=Members $dir;$seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($l in [IO.File]::ReadAllLines((Join-Path $dir $name))){
  Need ($l -match '^([A-F0-9]{64}) \*([A-Za-z0-9_./-]+)$') 'MANIFEST_FORMAT'
  $h=$Matches[1];$n=$Matches[2]
  Need ($n -ine $name -and $seen.Add($n) -and $m.ContainsKey($n) -and $m[$n] -ceq $h) 'MANIFEST_MISMATCH'
 }
 Need ($seen.Count -eq $count -and $m.Count -eq $count+1) 'MANIFEST_COUNT'
 return $m
}
function NewManifest([string]$dir,[string]$name){
 $m=Members $dir
 $lines=@($m.Keys|Where-Object{$_ -ine $name}|Sort-Object|ForEach-Object{$m[$_]+' *'+$_})
 [IO.File]::WriteAllLines((Join-Path $dir $name),[string[]]$lines,$enc)
}
function ReplaceExact([string]$s,[string]$old,[string]$new,[int]$count=1){
 Need ([regex]::Matches($s,[regex]::Escape($old)).Count -eq $count) ('PATCH_ANCHOR_COUNT '+$old)
 return $s.Replace($old,$new)
}
function ReadSource([string]$p,[string]$expected){
 Need ((SHA $p) -ceq $expected) ('PARENT_CODE_SHA '+$p)
 return [IO.File]::ReadAllText($p)
}
function WriteSource([string]$p,[string]$s){[IO.File]::WriteAllText($p,$s,$enc)}
Need (!(Test-Path -LiteralPath $pkg) -and !(Test-Path -LiteralPath $zipOut) -and !(Test-Path -LiteralPath $receipt)) 'NEW_CANDIDATE_COLLISION'
Need ((SHA $parent) -ceq $parentSHA -and (SHA $helper) -ceq $helperSHA) 'INPUT_HASH'
TestAst $helper
$z=[IO.Compression.ZipFile]::OpenRead($parent)
try{
 $names=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($e in $z.Entries){Need ($e.FullName -match '^[A-Za-z0-9_./-]+$' -and !$e.FullName.StartsWith('/') -and !$e.FullName.Contains('..') -and !$e.FullName.EndsWith('/') -and $names.Add($e.FullName)) 'UNSAFE_ZIP_ENTRY'}
 Need ($names.Count -eq 54) 'PARENT_ZIP_COUNT'
}finally{$z.Dispose()}
[void][IO.Directory]::CreateDirectory($work)
[IO.Compression.ZipFile]::ExtractToDirectory($parent,$pkg)
$old=CheckManifest $pkg 'SHA256SUMS.txt' 53
$engine=Join-Path $pkg 'Engine'
$null=CheckManifest $engine 'BlueLite_Package_SHA256.txt' 50
$oldHelper=Join-Path $engine 'BlueLite_OP46_CacheSeed_v3.ps1'
$newHelper=Join-Path $engine 'BlueLite_OP46_CacheSeed_v5.ps1'
Need ((SHA $oldHelper) -ceq '952F1D9DE65E079363DFCEC0C135DD668CFE36E07FDA061305B511F7F06B350C') 'LEGACY_HELPER_HASH'
[IO.File]::Copy($helper,$newHelper,$false)
# Remove only the legacy member from this newly extracted package, never an old ZIP or external file.
[IO.File]::Delete($oldHelper)
$controller=Join-Path $engine 'BlueLite_OP46_BuildController_v1.ps1'
$c=ReadSource $controller 'A697AE7601F00692F3F7D4EC3120C19F7F1D803946C213A0BBAC3FCF2B77D84F'
$c=ReplaceExact $c 'BlueLite_OP46_CacheSeed_v3.ps1' 'BlueLite_OP46_CacheSeed_v5.ps1' 4
$nl=if($c.Contains(([string][char]13)+[char]10)){[string][char]13+[char]10}else{[string][char]10}
$c=ReplaceExact $c '  $rec.CacheManifestSHA256=SHA $CacheManifestPath' ('  Need ($manifest.schema -ceq ''BlueLite.OriginalVendorSourceSHA1Cache.v2'') ''CACHE_DYNAMIC_SCHEMA_REQUIRED'''+$nl+'  $rec.CacheManifestSHA256=SHA $CacheManifestPath')
$c=ReplaceExact $c ' $env:BLUELITE_VERIFIED_STAGE=$deep' ((@(
 ' # Pin original source cache and the already resolved PS7 executable for the entire native child.',
 ' $cacheEnvNames=@(''BLUELITE_VERIFIED_STAGE'',''BLUELITE_OP46_CACHE_MANIFEST'',''BLUELITE_OP46_SOURCE_VENDOR_SHA256'',''BLUELITE_OP46_LOGS'',''BLUELITE_OP29_CACHE_MANIFEST_SHA256'',''BLUELITE_OP29_PS7'')',
 ' $previousCacheEnv=@{}',
 ' foreach($envName in $cacheEnvNames){$previousCacheEnv[$envName]=[Environment]::GetEnvironmentVariable($envName,''Process'')}',
 ' if($CacheManifestPath){Need ((SHA $CacheManifestPath) -ceq $rec.CacheManifestSHA256) ''CACHE_MANIFEST_CHANGED_AFTER_PARENT_AUDIT''}',
 ' $env:BLUELITE_OP29_CACHE_MANIFEST_SHA256=if($CacheManifestPath){$rec.CacheManifestSHA256}else{$null}',
 ' $env:BLUELITE_OP29_PS7=$pwsh',
 ' $env:BLUELITE_VERIFIED_STAGE=$deep'
 ) -join $nl))
$oldFinally=(@(
 '  Remove-Item Env:BLUELITE_OP46_CACHE_MANIFEST -ErrorAction SilentlyContinue',
 '  Remove-Item Env:BLUELITE_OP46_SOURCE_VENDOR_SHA256 -ErrorAction SilentlyContinue',
 '  Remove-Item Env:BLUELITE_OP46_LOGS -ErrorAction SilentlyContinue'
) -join $nl)
$c=ReplaceExact $c $oldFinally '  foreach($envName in $cacheEnvNames){[Environment]::SetEnvironmentVariable($envName,$previousCacheEnv[$envName],''Process'')}'
WriteSource $controller $c
$cmd=Join-Path $engine 'BlueLite\BlueLite_UUP.cmd'
$u=ReadSource $cmd 'D6C94056D7BF3EEB6BA156A180F9620B4A47A327D6EB83F9AA59206612C3BE5C'
$u=ReplaceExact $u 'pwsh.exe -NoProfile -NonInteractive -File "BlueLite_OP46_CacheSeed_v3.ps1"' '"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "BlueLite_OP46_CacheSeed_v5.ps1"' 2
$nl=if($u.Contains(([string][char]13)+[char]10)){[string][char]13+[char]10}else{[string][char]10}
$anchor='echo === Bootstrapping converter from ORIGINAL UUP files\ manifests . . .'
$bootstrap=@(
 $anchor,
 'if defined BLUELITE_OP46_CACHE_MANIFEST (',
 ' if not exist "%BLUELITE_OP29_PS7%" goto :FAIL',
 ' echo [OP29] Reusing only converter bytes verified against ORIGINAL UUP descriptor SHA256.',
 ' "%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "BlueLite_OP46_CacheSeed_v5.ps1" -Mode Bootstrap -Kind Windows -CacheManifest "%BLUELITE_OP46_CACHE_MANIFEST%" -OriginalVendorZipSHA256 "%BLUELITE_OP46_SOURCE_VENDOR_SHA256%" -Logs "%BLUELITE_OP46_LOGS%"',
 ' if errorlevel 1 goto :FAIL',
 ')'
) -join $nl
$u=ReplaceExact $u $anchor $bootstrap
WriteSource $cmd $u
$g4=Join-Path $engine 'BlueLite\BlueLite_ResolveAppDependencies.ps1'
$g=ReadSource $g4 'F68D939DEC5C8CF55E2E2F234B395FCD0128E346C1ACC881E2C9061579FCF7AC'
$g=ReplaceExact $g '& pwsh.exe -NoProfile -NonInteractive -File (Join-Path (Split-Path -Parent $PSScriptRoot) ''BlueLite_OP46_CacheSeed_v3.ps1'')' '& $env:BLUELITE_OP29_PS7 -NoProfile -NonInteractive -File (Join-Path (Split-Path -Parent $PSScriptRoot) ''BlueLite_OP46_CacheSeed_v5.ps1'')'
WriteSource $g4 $g
NewManifest $engine 'BlueLite_Package_SHA256.txt'
NewManifest $pkg 'SHA256SUMS.txt'
$new=CheckManifest $pkg 'SHA256SUMS.txt' 53
$null=CheckManifest $engine 'BlueLite_Package_SHA256.txt' 50
$changed=@($old.Keys|Where-Object{$new.ContainsKey($_) -and $old[$_] -cne $new[$_]}|Sort-Object)
$removed=@($old.Keys|Where-Object{!$new.ContainsKey($_)})
$added=@($new.Keys|Where-Object{!$old.ContainsKey($_)})
$expected=@('Engine/BlueLite_OP46_BuildController_v1.ps1','Engine/BlueLite/BlueLite_UUP.cmd','Engine/BlueLite/BlueLite_ResolveAppDependencies.ps1','Engine/BlueLite_Package_SHA256.txt','SHA256SUMS.txt')
Need (@(Compare-Object $expected $changed).Count -eq 0 -and $removed.Count -eq 1 -and $removed[0] -ceq 'Engine/BlueLite_OP46_CacheSeed_v3.ps1' -and $added.Count -eq 1 -and $added[0] -ceq 'Engine/BlueLite_OP46_CacheSeed_v5.ps1') 'UNEXPECTED_DELTA'
$asts=0
foreach($f in Get-ChildItem -LiteralPath $pkg -Recurse -File -Filter '*.ps1'){TestAst $f.FullName;$asts++}
[IO.Compression.ZipFile]::CreateFromDirectory($pkg,$zipOut,[IO.Compression.CompressionLevel]::Optimal,$false)
Need ((SHA $parent) -ceq $parentSHA -and (SHA $newHelper) -ceq $helperSHA) 'POST_SOURCE_SHA'
$r=[ordered]@{Status='PASS_NEW_CACHE_PACKAGE_SOURCE_ONLY';PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');Parent=$parent;ParentSHA=$parentSHA;Candidate=$zipOut;CandidateSHA=(SHA $zipOut);Bytes=(Get-Item -LiteralPath $zipOut).Length;Members=$new.Count;InnerRows=50;OuterRows=53;ASTScripts=$asts;ASTErrors=0;Changed=$changed;Added=$added;Removed=$removed;Unchanged=$old.Count-$changed.Count-$removed.Count;HelperSHA=$helperSHA;MemberHashes=@($new.Keys|Sort-Object|ForEach-Object{[pscustomobject]@{Name=$_;SHA256=$new[$_]}});ImageRuntime='NOT_RUN';Download='NOT_RUN';NativeCacheCopy='NOT_RUN'}
[IO.File]::WriteAllText($receipt,($r|ConvertTo-Json -Depth 7),$enc)
$r|Select-Object Status,PID,ParentSHA,Candidate,CandidateSHA,Bytes,Members,InnerRows,OuterRows,ASTScripts,Changed,Added,Removed,Unchanged,HelperSHA|ConvertTo-Json -Depth 4
"RECEIPT_SHA256=$(SHA $receipt)"
