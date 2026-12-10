# Isolated tiny synthetic cache tests; no network, Windows payload, image or VM operations.
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$false
$root=$PSScriptRoot
$logs=Join-Path $root 'BlueLite_Logs'
$helper=Join-Path $root 'Sources\BlueLite_OP46_CacheSeed_v4.ps1'
$fixture=Join-Path $root 'Fixture'
$out=Join-Path $logs 'CacheFixtures.json'
if((Test-Path -LiteralPath $fixture) -or (Test-Path -LiteralPath $out)){throw 'FIXTURE_EXISTS'}
if((Get-FileHash -LiteralPath $helper).Hash -ne '933D38061B2ADC798E7DE7C6B054F9B00D42396FA22ACED83D158FA98A63BDDA'){throw 'HELPER_SHA'}
$enc=[Text.UTF8Encoding]::new($false)
$src=Join-Path $fixture 'Source'
$stage=Join-Path $fixture 'BlueLite_Stage_v11_3_OP29_Fixture'
$uups=Join-Path $stage 'UUPs'
$files=Join-Path $stage 'files'
$caseDir=Join-Path $fixture 'Cases'
foreach($dir in @($src,$uups,$files,$caseDir)){[void][IO.Directory]::CreateDirectory($dir)}
function NewText([string]$p,[string]$s){[IO.File]::WriteAllText($p,$s,$enc)}
function SHA([string]$p,[string]$kind='SHA256'){(Get-FileHash -LiteralPath $p -Algorithm $kind).Hash}
function DigestText([string]$s){[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($s)))}
$payloads=[ordered]@{'windows.cab'='WINDOWS-ONE';'shared.cab'='SHARED-ONE';'app.msix'='APPS-ONE';'missing.msix'='MISSING-ONE'}
foreach($n in $payloads.Keys){NewText (Join-Path $src $n) $payloads[$n]}
$w=[ordered]@{'windows.cab'=(SHA (Join-Path $src 'windows.cab') 'SHA1');'shared.cab'=(SHA (Join-Path $src 'shared.cab') 'SHA1')}
$a=[ordered]@{'shared.cab'=$w['shared.cab'];'app.msix'=(SHA (Join-Path $src 'app.msix') 'SHA1');'missing.msix'=(SHA (Join-Path $src 'missing.msix') 'SHA1')}
function WriteQueue([string]$p,$map){
 $s=foreach($n in $map.Keys){"https://example.invalid/"+$n;"  out="+$n;"  checksum=sha-1="+$map[$n];''}
 NewText $p ($s -join ([string][char]10))
}
function MapDigest($m){$ks=[string[]]@($m.Keys);[Array]::Sort($ks,[StringComparer]::Ordinal);$lines=foreach($k in $ks){$k+'='+$m[$k]};DigestText ($lines -join ([string][char]10))}
$win=Join-Path $fixture 'Windows.aria2';$apps=Join-Path $fixture 'Apps.aria2';$appSubset=Join-Path $fixture 'AppsSubset.aria2'
WriteQueue $win $w;WriteQueue $apps $a;WriteQueue $appSubset ([ordered]@{'shared.cab'=$a['shared.cab'];'app.msix'=$a['app.msix']})
$vendor=DigestText 'synthetic vendor identity only'
$conv=foreach($n in @('7zr.exe','uup-converter-wimlib.7z')){ $p=Join-Path $src $n;NewText $p ('SYNTHETIC FIXTURE '+$n);[pscustomobject]@{name=$n;sourcePath=$p;sha256=(SHA $p);bytes=(Get-Item -LiteralPath $p).Length} }
$desc=foreach($cv in $conv){"https://example.invalid/"+$cv.name;" out="+$cv.name;" checksum=sha-256="+$cv.sha256;''}
NewText (Join-Path $files 'converter_windows') ($desc -join ([string][char]10))
$rows=foreach($n in @('windows.cab','shared.cab','app.msix')){$p=Join-Path $src $n;[pscustomobject]@{name=$n;sourcePath=$p;sourceSHA1=(SHA $p 'SHA1');bytes=(Get-Item -LiteralPath $p).Length;role=if($n -eq 'shared.cab'){'Both'}elseif($n -eq 'windows.cab'){'Windows'}else{'Apps'}}}
$manifest=[ordered]@{schema='BlueLite.OriginalVendorSourceSHA1Cache.v2';sourceZipSHA=$vendor;converterArchiveSHA=$conv[1].sha256;converterExtractSHA=$conv[0].sha256;windowsCatalogPath=$win;appsCatalogPath=$apps;windowsIdentitySHA256=MapDigest $w;appsIdentitySHA256=MapDigest $a;sourceCount=3;sourceBytes=[long]($rows|Measure-Object bytes -Sum).Sum;sourceFiles=@($rows);converterFiles=@($conv)}
$base=Join-Path $fixture 'Manifest.json'
NewText $base ($manifest|ConvertTo-Json -Depth 8)
$baseSHA=SHA $base
$pwsh=Join-Path $PSHOME 'pwsh.exe'
$cases=[Collections.Generic.List[object]]::new()
function NewVariant([string]$name,[scriptblock]$change){
 $x=Get-Content -LiteralPath $base -Raw|ConvertFrom-Json
 & $change $x|Out-Null
 $p=Join-Path $caseDir ($name+'.json')
 NewText $p ($x|ConvertTo-Json -Depth 8)
 return $p
}
function InvokeCase([string]$name,[string]$mode,[string]$kind,[string]$manifestPath,[string]$official,[string]$active,[int]$exitExpected,[string]$reason='', [string]$vendorOverride='', [string]$dest='', [string]$pinOverride='', [int]$copies=-1,[int]$matched=-1,[int]$missing=-1){
 $cl=Join-Path $caseDir $name
 [void][IO.Directory]::CreateDirectory($cl)
 $env:BLUELITE_VERIFIED_STAGE=$stage
 $env:BLUELITE_OP29_CACHE_MANIFEST_SHA256=if($pinOverride){$pinOverride}else{SHA $manifestPath}
 if(!$vendorOverride){$vendorOverride=$vendor}
 if(!$dest){$dest=$uups}
 $native=Join-Path $cl 'Console.txt'
 $argList=@('-NoProfile','-NonInteractive','-File',$helper,'-Mode',$mode,'-Kind',$kind,'-CacheManifest',$manifestPath,'-OriginalVendorZipSHA256',$vendorOverride,'-OfficialQueueFile',$official,'-ActiveQueueFile',$active,'-UUPDirectory',$dest,'-Logs',$cl)
 if($mode -eq 'Audit'){$argList+= '-FullHash'}
 & $pwsh @argList *> $native
 $exit=$LASTEXITCODE
 $rs=@(Get-ChildItem -LiteralPath $cl -Filter '*_Receipt.json' -File)
 if($rs.Count -ne 1){throw "FIXTURE_RECEIPT_COUNT $name $exit"}
 $r=Get-Content -LiteralPath $rs[0].FullName -Raw|ConvertFrom-Json
 if($exit -ne $exitExpected -or ($reason -and $r.Reason -cne $reason) -or ($exitExpected -eq 0 -and !$r.Status.StartsWith('PASS_')) -or ($exitExpected -eq 17 -and $r.Status -cne 'HOLD')){throw "FIXTURE_RESULT $name exit=$exit reason=$($r.Reason)"}
 if(($copies -ge 0 -and $r.FilesSeeded -ne $copies) -or ($matched -ge 0 -and $r.AlreadyMatched -ne $matched) -or ($missing -ge 0 -and $r.MissingCacheCanDownload -ne $missing) -or $r.QueueModified -or $r.ImageModified -or $r.OriginalFilesModified){throw "FIXTURE_SCOPE $name"}
 $cases.Add([pscustomobject]@{Name=$name;Exit=$exit;Reason=$r.Reason;Receipt=$rs[0].FullName;ReceiptSHA=SHA $rs[0].FullName;ConsoleSHA=SHA $native;Seeded=$r.FilesSeeded;AlreadyMatched=$r.AlreadyMatched;Missing=$r.MissingCacheCanDownload})
}
try{
 InvokeCase 'AuditWindows' 'Audit' 'Windows' $base $win $win 0 -copies 0 -missing 0
 InvokeCase 'AuditAppsSubset' 'Audit' 'Apps' $base $apps $appSubset 0 -copies 0 -missing 0
 InvokeCase 'SeedWindows' 'Seed' 'Windows' $base $win $win 0 -copies 2 -matched 0 -missing 0
 InvokeCase 'SeedAppsShared' 'Seed' 'Apps' $base $apps $appSubset 0 -copies 1 -matched 1 -missing 0
 InvokeCase 'SeedMissingRow' 'Seed' 'Apps' $base $apps $apps 0 -copies 0 -matched 2 -missing 1
 InvokeCase 'BootstrapVerified' 'Bootstrap' 'Windows' $base $win $win 0 -copies 2 -matched 0 -missing 0
 InvokeCase 'BootstrapExisting' 'Bootstrap' 'Windows' $base $win $win 0 -copies 0 -matched 2 -missing 0
 InvokeCase 'WrongVendor' 'Audit' 'Windows' $base $win $win 17 'CACHE_VENDOR_IDENTITY' -vendorOverride ('0'*64)
 $p=NewVariant 'WrongRole' {param($x)$x.sourceFiles[0].role='Apps'}
 InvokeCase 'WrongRole' 'Audit' 'Windows' $p $win $win 17 'CACHE_ROW_ROLE'
 $p=NewVariant 'WrongHash' {param($x)$x.sourceFiles[0].sourceSHA1='0'*40}
 InvokeCase 'WrongHash' 'Audit' 'Windows' $p $win $win 17 'CACHE_ROW_WINDOWS_SHA'
 $p=NewVariant 'WrongCount' {param($x)$x.sourceCount=4}
 InvokeCase 'WrongCount' 'Audit' 'Windows' $p $win $win 17 'CACHE_DECLARED_COUNT'
 $p=NewVariant 'WrongBytes' {param($x)$x.sourceBytes++}
 InvokeCase 'WrongBytes' 'Audit' 'Windows' $p $win $win 17 'CACHE_DECLARED_BYTES'
 $p=NewVariant 'WrongCatalogDigest' {param($x)$x.windowsIdentitySHA256='0'*64}
 InvokeCase 'WrongCatalogDigest' 'Audit' 'Windows' $p $win $win 17 'CACHE_CATALOG_DIGEST'
 $p=NewVariant 'Duplicate' {param($x)$x.sourceFiles=@($x.sourceFiles)+@($x.sourceFiles[0]);$x.sourceCount++;$x.sourceBytes+=$x.sourceFiles[0].bytes}
 InvokeCase 'Duplicate' 'Audit' 'Windows' $p $win $win 17 'CACHE_ROW_DUPLICATE'
 $bad=Join-Path $fixture 'Foreign.aria2';WriteQueue $bad ([ordered]@{'foreign.cab'=('0'*40)})
 InvokeCase 'ForeignActive' 'Audit' 'Apps' $base $apps $bad 17 'CACHE_ACTIVE_FOREIGN_OR_CHANGED'
 $pruned=Join-Path $fixture 'Pruned.aria2';WriteQueue $pruned ([ordered]@{'windows.cab'=$w['windows.cab']})
 InvokeCase 'PrunedWindows' 'Audit' 'Windows' $base $win $pruned 17 'CACHE_WINDOWS_QUEUE_PRUNED'
 InvokeCase 'WrongPin' 'Seed' 'Windows' $base $win $win 17 'CACHE_PARENT_MANIFEST_PIN' -pinOverride ('0'*64)
 InvokeCase 'WrongDestination' 'Seed' 'Windows' $base $win $win 17 'CACHE_OWNED_DESTINATION' -dest $src
 $p=NewVariant 'Traversal' {param($x)$x.sourceFiles[0].sourcePath=Join-Path $src '..\Source\windows.cab'}
 InvokeCase 'Traversal' 'Audit' 'Windows' $p $win $win 17 'CACHE_UNSAFE_PATH'
 $changedDir=Join-Path $fixture 'Changed';[void][IO.Directory]::CreateDirectory($changedDir);$changed=Join-Path $changedDir 'windows.cab';NewText $changed 'WINDOWS-TWO'
 $p=NewVariant 'ChangedSource' {param($x)$x.sourceFiles[0].sourcePath=$changed}
 InvokeCase 'ChangedSource' 'Audit' 'Windows' $p $win $win 17 'CACHE_SOURCE_SHA1'
 $p=NewVariant 'MissingSource' {param($x)$x.sourceFiles[2].sourcePath=Join-Path $fixture 'Absent\app.msix'}
 InvokeCase 'MissingSourceAudit' 'Audit' 'Apps' $p $apps $appSubset 0 -missing 1
 $dest=Join-Path $uups 'windows.cab';NewText $dest 'WINDOWS-TWO'
 InvokeCase 'ExistingConflict' 'Seed' 'Windows' $base $win $win 17 'CACHE_EXISTING_DESTINATION_CONFLICT'
 # Restore only this owned fixture, never a real original.
 NewText $dest $payloads['windows.cab']
 $p=NewVariant 'ConverterDescriptorMismatch' {param($x)$x.converterExtractSHA='0'*64}
 InvokeCase 'ConverterDescriptorMismatch' 'Bootstrap' 'Windows' $p $win $win 17 'CACHE_BOOTSTRAP_DESCRIPTOR_IDENTITY'
 if($cases.Count -ne 23 -or (SHA $base) -ne $baseSHA){throw 'CASE_COUNT_OR_MANIFEST_CHANGED'}
 $final=foreach($n in @('windows.cab','shared.cab','app.msix')){$p=Join-Path $uups $n;[pscustomobject]@{Name=$n;Path=$p;SHA1=SHA $p 'SHA1';SourceSHA1=SHA (Join-Path $src $n) 'SHA1'}}
 $r=[pscustomobject]@{Status='PASS_SYNTHETIC_CACHE_FIXTURES';PID=$PID;CaseCount=$cases.Count;Cases=@($cases.ToArray());ManifestSHA=$baseSHA;Final=@($final);HelperSHA=SHA $helper;RealPayloadCopied=$false;ImageRuntime='NOT_RUN'}
 NewText $out ($r|ConvertTo-Json -Depth 8)
 $r|Select-Object Status,PID,CaseCount,ManifestSHA,RealPayloadCopied|ConvertTo-Json
 "RECEIPT_SHA=$(SHA $out)"
}finally{
 Remove-Item Env:BLUELITE_VERIFIED_STAGE -ErrorAction SilentlyContinue
 Remove-Item Env:BLUELITE_OP29_CACHE_MANIFEST_SHA256 -ErrorAction SilentlyContinue
}
