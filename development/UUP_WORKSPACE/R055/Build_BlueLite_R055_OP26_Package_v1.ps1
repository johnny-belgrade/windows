# R055 OP26 build of a new source-only candidate ZIP, never executes its runtime.
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=$PSScriptRoot
$src=Join-Path $root 'Sources'
$work=Join-Path $root 'BlueLite_Work'
$logs=Join-Path $root 'BlueLite_Logs'
$pkg=Join-Path $work 'Package'
$zipOut=Join-Path $work 'BlueLite_PRE_MAX_26300x_R055_OP26_v1.zip'
$receipt=Join-Path $logs 'PackageBuild.json'
$oldZip='C:\work\_UUP\R055_PREMAX_Universal_26300x_OP18_v1\BlueLite_PRE_MAX_26300x_R055_OP18_v1.zip'
$oldSha='789EEC8313ECB23FE44B8867846B4883DC748312437885DBEEE06454B9A55A8B'
$enc=[Text.UTF8Encoding]::new($false)
function HashFile([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function GitBlob([string]$p){
    $b=[IO.File]::ReadAllBytes($p)
    $h=[Text.Encoding]::ASCII.GetBytes(('blob '+$b.Length+[char]0))
    [Convert]::ToHexString([Security.Cryptography.SHA1]::HashData([byte[]]($h+$b))).ToLowerInvariant()
}
function TestAst([string]$p){
    $t=$null;$e=$null
    $null=[System.Management.Automation.Language.Parser]::ParseFile($p,[ref]$t,[ref]$e)
    if($e.Count){throw "AST_HOLD $p $($e[0].Message)"}
}
function GetMembers([string]$dir){
    $map=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach($f in Get-ChildItem -LiteralPath $dir -Recurse -File -Force){
        if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'REPARSE_FILE'}
        $rel=[IO.Path]::GetRelativePath($dir,$f.FullName).Replace('\','/')
        if($rel -notmatch '^[A-Za-z0-9_./-]+$' -or $rel.Contains('..') -or !$map.TryAdd($rel,(HashFile $f.FullName))){throw 'UNSAFE_MEMBER'}
    }
    return $map
}
function TestManifest([string]$dir,[string]$manifest,[int]$count){
    $m=GetMembers $dir
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach($line in [IO.File]::ReadAllLines((Join-Path $dir $manifest))){
        if($line -notmatch '^([A-F0-9]{64}) \*([A-Za-z0-9_./-]+)$'){throw 'MANIFEST_ROW'}
        $digest=$Matches[1];$rel=$Matches[2]
        if($rel -ieq $manifest -or !$seen.Add($rel) -or !$m.ContainsKey($rel) -or $m[$rel] -cne $digest){throw "MANIFEST_MISMATCH $rel"}
    }
    if($seen.Count -ne $count -or $m.Count -ne $count+1){throw "MANIFEST_COUNT $manifest $($seen.Count) $($m.Count)"}
    return $m
}
function NewManifest([string]$dir,[string]$manifest){
    $m=GetMembers $dir
    $lines=@($m.Keys|Where-Object{$_ -ine $manifest}|Sort-Object|ForEach-Object{$m[$_]+' *'+$_})
    [IO.File]::WriteAllLines((Join-Path $dir $manifest),[string[]]$lines,$enc)
}
function ReplaceOnce([string]$text,[string]$old,[string]$new){
    if([regex]::Matches($text,[regex]::Escape($old)).Count -ne 1){throw "PATCH_ANCHOR_COUNT: $old"}
    return $text.Replace($old,$new)
}
if((Test-Path -LiteralPath $pkg) -or (Test-Path -LiteralPath $zipOut) -or (Test-Path -LiteralPath $receipt)){throw 'NEW_CANDIDATE_COLLISION'}
if((HashFile $oldZip) -cne $oldSha){throw 'ORIGINAL_OP18_ZIP_HASH'}
$z=[IO.Compression.ZipFile]::OpenRead($oldZip)
try{
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach($e in $z.Entries){
        if($e.FullName -notmatch '^[A-Za-z0-9_./-]+$' -or $e.FullName.StartsWith('/') -or $e.FullName.Contains('..') -or $e.FullName.EndsWith('/') -or !$seen.Add($e.FullName)){throw 'ORIGINAL_ZIP_MEMBER_UNSAFE'}
    }
    if($seen.Count -ne 50){throw "ORIGINAL_ZIP_COUNT $($seen.Count)"}
}finally{$z.Dispose()}
[void][IO.Directory]::CreateDirectory($work)
[IO.Compression.ZipFile]::ExtractToDirectory($oldZip,$pkg)
$oldMembers=TestManifest $pkg 'SHA256SUMS.txt' 49
$oldInner=TestManifest (Join-Path $pkg 'Engine') 'BlueLite_Package_SHA256.txt' 46
$bl=Join-Path $pkg 'Engine\BlueLite'
$files=[ordered]@{
    'BlueLite_WifiPolicy_R055_OP24_v1.ps1'='5dcb48ce431db968f13bf539f91a8b25648b94d5'
    'BlueLite_WifiSourceBinding_R055_OP26_v1.ps1'='0ef7571346a4adc54859a81d3740e6bfcc544ef1'
    'BlueLite_WifiApply_R055_OP26_v1.ps1'='04ed19da5e5a3349d8a8bfe7339e0a6d0d3a1e1b'
    'BlueLite_WifiStepQA_R055_OP26_v1.ps1'='cd732ecb9efa95faa2c55573708d49b1d2d925a0'
}
$inputs=foreach($n in $files.Keys){
    $from=Join-Path $src $n;$to=Join-Path $bl $n
    if((GitBlob $from) -cne $files[$n]){throw "MODULE_GIT_BLOB $n"}
    TestAst $from
    [IO.File]::Copy($from,$to,$false)
    if((HashFile $from) -cne (HashFile $to)){throw 'MODULE_COPY_MISMATCH'}
    [pscustomobject]@{Name=$n;GitBlob=$files[$n];SHA256=(HashFile $to)}
}
$hook=Join-Path $bl 'BlueLite_PreDebloatWim.ps1'
$before=HashFile $hook
if($before -cne '7ABF0C8D9FF46CA65A08159DBD769788BD8CEA6BAC745C5552DDD8D427D8440D'){throw 'ORIGINAL_HOOK_HASH'}
$raw=[IO.File]::ReadAllText($hook)
$nl=if($raw.Contains(([string][char]13)+[char]10)){[string][char]13+[char]10}else{[string][char]10}
$anchor1='    Assert-ProtectedFloor $mountDir $protectedFloor ''PRE-DEBLOAT VM/NETWORK/STORAGE FLOOR'' $actions'
$old1=$anchor1+$nl+$nl+'    # MUTATION STARTS HERE: offline SOFTWARE policy layer only.'
$insert1=@(
    $anchor1,
    '',
    '    # R055 OP26: exact source-bound OEM WiFi plan, native per-capability verification.',
    '    . (Join-Path $PSScriptRoot ''BlueLite_WifiPolicy_R055_OP24_v1.ps1'')',
    '    . (Join-Path $PSScriptRoot ''BlueLite_WifiSourceBinding_R055_OP26_v1.ps1'')',
    '    . (Join-Path $PSScriptRoot ''BlueLite_WifiApply_R055_OP26_v1.ps1'')',
    '    $wifiBinding=Read-BlueLiteWifiSourceBinding -StageRoot (Get-Location).Path -LogRoot $logDir -ActualBuild $actualBuild',
    '    $wifiPlan=Get-BlueLiteWifiRemovalPlan $wifiBinding.Build $wifiBinding.Architecture $wifiBinding.Edition $wifiBinding.Language @(Get-BlueLiteWifiNativeInventory $mountDir) @($wifiBinding.Names)',
    '    $wifiEvidence=Join-Path $logDir ("WiFi-"+$actualBuild)',
    '    Invoke-BlueLiteWifiPlan -Mount $mountDir -Plan $wifiPlan -Binding $wifiBinding -EvidenceRoot $wifiEvidence -VerifierPath (Join-Path $PSScriptRoot ''BlueLite_WifiStepQA_R055_OP26_v1.ps1'')',
    '    [void]$actions.Add("OEM WIFI EXACT NATIVE + FRESH QA: $($wifiPlan.Targets.Count); original UUP queue unchanged; OEM drivers may be installed separately from manufacturer-signed INF.")',
    '',
    '    # Existing offline SOFTWARE policy layer follows the recorded OEM WiFi operation.'
) -join $nl
$raw=ReplaceOnce $raw $old1 $insert1
$anchor2='        if (-not (Match-Any $cap.Name $capPatterns) -or $cap.State -eq ''NotPresent'') { continue }'
$new2='        if (([string]$cap.Name).StartsWith(''Microsoft.Windows.Wifi.Client.'',[StringComparison]::OrdinalIgnoreCase)) { continue }'+$nl+$anchor2
$raw=ReplaceOnce $raw $anchor2 $new2
$anchor3='    $postCaps=@(Get-WindowsCapability -Path $mountDir -ErrorAction Stop)'
$new3=$anchor3+$nl+'    $null=Assert-BlueLiteWifiFinalState $wifiPlan $postCaps'+$nl+'    [void]$actions.Add("OEM WIFI FINAL EXACT TARGET AND PROTECTED CAPABILITY GATE PASS")'
$raw=ReplaceOnce $raw $anchor3 $new3
[IO.File]::WriteAllText($hook,$raw,$enc)
TestAst $hook
NewManifest (Join-Path $pkg 'Engine') 'BlueLite_Package_SHA256.txt'
NewManifest $pkg 'SHA256SUMS.txt'
$newMembers=TestManifest $pkg 'SHA256SUMS.txt' 53
$newInner=TestManifest (Join-Path $pkg 'Engine') 'BlueLite_Package_SHA256.txt' 50
$changed=@($oldMembers.Keys|Where-Object{$oldMembers[$_] -cne $newMembers[$_]}|Sort-Object)
$added=@($newMembers.Keys|Where-Object{!$oldMembers.ContainsKey($_)}|Sort-Object)
$removed=@($oldMembers.Keys|Where-Object{!$newMembers.ContainsKey($_)})
$expectChanged=@('Engine/BlueLite/BlueLite_PreDebloatWim.ps1','Engine/BlueLite_Package_SHA256.txt','SHA256SUMS.txt')
$expectAdded=@($files.Keys|ForEach-Object{'Engine/BlueLite/'+$_})
if($removed.Count -ne 0 -or @(Compare-Object $expectChanged $changed).Count -ne 0 -or @(Compare-Object $expectAdded $added).Count -ne 0){throw 'UNEXPECTED_PACKAGE_MEMBER_DIFF'}
$astCount=0
foreach($f in Get-ChildItem -LiteralPath $pkg -Recurse -File -Filter '*.ps1'){TestAst $f.FullName;$astCount++}
[IO.Compression.ZipFile]::CreateFromDirectory($pkg,$zipOut,[IO.Compression.CompressionLevel]::Optimal,$false)
if((HashFile $oldZip) -cne $oldSha){throw 'ORIGINAL_ZIP_CHANGED'}
$r=[ordered]@{Status='PASS_NEW_SOURCE_ONLY_CANDIDATE';PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');ParentZip=$oldZip;ParentSHA256=$oldSha;CandidateZip=$zipOut;CandidateBytes=(Get-Item -LiteralPath $zipOut).Length;CandidateSHA256=(HashFile $zipOut);PackageMembers=$newMembers.Count;InnerManifestRows=$newInner.Count-1;OuterManifestRows=$newMembers.Count-1;ASTScripts=$astCount;ASTErrors=0;HookBeforeSHA=$before;HookAfterSHA=(HashFile $hook);Changed=$changed;Added=$added;Removed=$removed;Unchanged=$oldMembers.Count-$changed.Count;ModuleSources=@($inputs);ImageRuntime='NOT_RUN';SourceDownload='NOT_RUN';NativeRemoval='NOT_RUN'}
[IO.File]::WriteAllText($receipt,($r|ConvertTo-Json -Depth 8),$enc)
$r|ConvertTo-Json -Depth 8
"RECEIPT_SHA256=$(HashFile $receipt)"
