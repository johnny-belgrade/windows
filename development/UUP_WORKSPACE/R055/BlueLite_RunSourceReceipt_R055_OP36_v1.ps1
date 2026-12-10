# PS7 source-only receipt, not native servicing authorization.
Set-StrictMode -Version Latest
function Get-BL36ZipMember($Zip,[string]$Name){
 $m=@($Zip.Entries|Where-Object FullName -ceq $Name)
 if($m.Count -ne 1 -or $m[0].Length -lt 1 -or $m[0].Length -gt 1048576){throw 'SOURCE_ZIP_MEMBER'}
 $s=$m[0].Open();try{$ms=[IO.MemoryStream]::new();try{$s.CopyTo($ms);$b=$ms.ToArray()}finally{$ms.Dispose()}}finally{$s.Dispose()}
 [pscustomobject]@{SHA=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($b));Text=[Text.Encoding]::UTF8.GetString($b)}
}
function Get-BL36SourceReceipt {
 param([string]$Stage,[string]$OriginalArchive,[string]$ArchiveSHA,[string]$RunId,[string]$Nonce)
 $root=[IO.Path]::GetFullPath($Stage).TrimEnd([char]92)
 if($root -ine $Stage -or !$root.StartsWith('C:\work\',[StringComparison]::OrdinalIgnoreCase) -or $root.Length -gt 96 -or $RunId -notmatch '^[A-Za-z0-9_-]{8,64}$' -or $Nonce -cnotmatch '^[A-F0-9]{32}$'){throw 'SOURCE_RUN_SCOPE'}
 $start=[datetimeoffset]::UtcNow
 Assert-BL35Hash $OriginalArchive $ArchiveSHA
 $z=[IO.Compression.ZipFile]::OpenRead($OriginalArchive)
 try{$launch=Get-BL36ZipMember $z 'uup_download_windows.cmd';$cfg=Get-BL36ZipMember $z 'ConvertConfig.ini'}finally{$z.Dispose()}
 $l=Join-Path $root 'BlueLite_Logs';$u=Join-Path $root 'UUPs'
 Assert-BL35Hash (Join-Path $root 'uup_download_windows.cmd') $launch.SHA
 Assert-BL35Hash (Join-Path $l 'OriginalUUP_ConvertConfig.ini') $cfg.SHA
 $resolved=Join-Path $l 'ResolvedUUP.json';$s=Get-Content -LiteralPath $resolved -Raw|ConvertFrom-Json
 $title=[regex]::Matches($launch.Text,'(?im)^title (26300\.\d+)_amd64_en-us_professional_([a-f0-9]{8}) download\s*$')
 if($title.Count -ne 1){throw 'SOURCE_ORIGINAL_TITLE'}
 $urls=@([regex]::Matches($launch.Text,'(?i)https://uupdump\.net/get\.php\?[^"\r\n]+')|ForEach-Object Value|Sort-Object -Unique)
 $win=@($urls|Where-Object{$_ -match '&pack=en-us&edition=professional&aria2=2$'})
 $app=@($urls|Where-Object{$_ -match '&pack=neutral&edition=app&aria2=2$'})
 if($win.Count -ne 1 -or $app.Count -ne 1){throw 'SOURCE_ORIGINAL_URLS'}
 $wid=Convert-BL35Uuid ([regex]::Match($win[0],'[?&]id=([^&]+)').Groups[1].Value)
 $aid=Convert-BL35Uuid ([regex]::Match($app[0],'[?&]id=([^&]+)').Groups[1].Value)
 if($wid -cne $aid -or $wid -cne (Convert-BL35Uuid $s.UUP_ID) -or !$wid.StartsWith($title[0].Groups[2].Value,[StringComparison]::OrdinalIgnoreCase) -or $s.UUP_BUILD -cne $title[0].Groups[1].Value -or $s.UUP_ARCH -ine 'amd64' -or $s.UUP_PACK -ine 'en-us' -or $s.UUP_EDITION -ine 'professional' -or $s.UUP_WINDOWS_URL -cne $win[0] -or $s.UUP_APPS_URL -cne $app[0] -or $s.SOURCE_LAUNCHER_SHA256 -cne $launch.SHA -or $s.SOURCE_CONFIG_SHA256 -cne $cfg.SHA){throw 'SOURCE_ARCHIVE_RESOLVED_MISMATCH'}
 $g4=Join-Path $l 'ResolveAppDependencies.log';$original=Join-Path $l 'AppsQueue.original.txt';$active=Join-Path $l 'AppsQueue.filtered.txt';$windows=Join-Path $l 'WindowsQueue.original.txt';$ledger=Join-Path $l 'ContentSHA1.log'
 $d4p=Join-Path $l 'SourceTriad.log.json';$d4=Get-Content -LiteralPath $d4p -Raw|ConvertFrom-Json
 if($d4.status -cne 'SOURCE_TRIAD_D4_PASS' -or $d4.build -cne $s.UUP_BUILD){throw 'SOURCE_D4_STATUS'}
 Assert-BL35Hash $windows $d4.windows_queue_sha256
 $triad=@('List of files UUP.txt','File_renaming_script.cmd','SHA-1 checksums file.txt')
 foreach($n in $triad){Assert-BL35Hash (Join-Path $root $n) $d4.source_sha256.$n}
 $o=Read-BL35Queue $original;$a=Read-BL35Queue $active;$w=Read-BL35Queue $windows
 if($w.Count -ne $d4.count -or $w.Count -ne $d4.guids){throw 'SOURCE_D4_COUNT'}
 $all=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($n in $w.Keys){$all.Add($n,$w[$n])}
 foreach($n in $a.Keys){
  if(!$o.ContainsKey($n) -or $o[$n] -cne $a[$n]){throw 'SOURCE_APP_SUBSET'}
  if($all.ContainsKey($n)){if($all[$n] -cne $a[$n]){throw 'SOURCE_QUEUE_CONFLICT'}}else{$all.Add($n,$a[$n])}
 }
 $lines=[IO.File]::ReadAllLines($ledger)
 if($lines[0] -notmatch '^CONTENT_SHA1_PASS files=(\d+) bytes=(\d+)$' -or [int]$Matches[1] -ne $all.Count){throw 'SOURCE_LEDGER_COUNT'}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($line in @($lines|Select-Object -Skip 1)){
  if($line -notmatch '^PASS ([A-F0-9]{40}) (.+)$'){throw 'SOURCE_LEDGER_ROW'}
  $h=$Matches[1];$n=$Matches[2]
  if(!$seen.Add($n) -or !$all.ContainsKey($n) -or $all[$n] -cne $h){throw 'SOURCE_LEDGER_MISMATCH'}
 }
 if($seen.Count -ne $all.Count){throw 'SOURCE_LEDGER_MISSING'}
 $g=[IO.File]::ReadAllLines($g4)
 if($g[0] -cne 'BlueLite v1.0 AppX dependency closure'){throw 'SOURCE_G4_HEADER'}
 foreach($line in @("Original Apps queue records: $($o.Count)","Final Apps queue records: $($a.Count)",'Unresolved external/system dependencies: 0','UNRESOLVED (no matching Apps-queue payload):')){if(@($g|Where-Object{$_ -ceq $line}).Count -ne 1){throw 'SOURCE_G4_COUNTS'}}
 $passes=@($g|Where-Object{$_ -match '^PASS \d+: manifests=\d+, identities=\d+, activeRecords=\d+$'})
 if(!$passes.Count -or @($g|Where-Object{$_ -ceq "Passes: $($passes.Count)"}).Count -ne 1 -or $passes[-1] -notmatch "^PASS $($passes.Count): manifests=\d+, identities=\d+, activeRecords=$($a.Count)$"){throw 'SOURCE_G4_FINAL_PASS'}
 $tail=[Array]::IndexOf($g,'UNRESOLVED (no matching Apps-queue payload):')
 if(@($g|Select-Object -Skip ($tail+1)|Where-Object{![string]::IsNullOrWhiteSpace($_)}).Count){throw 'SOURCE_G4_TAIL'}
 $plan=Get-BLStageAppxPlan (Join-Path $u 'Apps') $root $g4 $resolved (Join-Path $root 'BlueLite\BlueLite_RequiredStagingApps.txt')
 $payload=@($plan.Files|Where-Object{[IO.Path]::GetExtension($_.Relative) -in '.appx','.msix','.appxbundle','.msixbundle'})
 $checked=[Collections.Generic.List[object]]::new()
 foreach($n in $a.Keys){
  $m=@($payload|Where-Object{[IO.Path]::GetFileName($_.Relative) -ieq $n})
  if($m.Count -eq 1){$p=Join-Path $root $m[0].Relative}
  elseif($m.Count -eq 0 -and $n -ieq "$wid.AggregatedMetadata.cab"){$p=Join-Path $u $n}
  else{throw "SOURCE_SORTED_QUEUE_CARDINALITY $n"}
  $hash=(Get-FileHash -LiteralPath $p -Algorithm SHA1).Hash
  if($hash -cne $a[$n]){throw "SOURCE_PHYSICAL_SHA1 $n"}
  $checked.Add([pscustomobject]@{Name=$n;SHA1=$hash;Path=$p;SHA256=(Get-FileHash -LiteralPath $p).Hash})
 }
 foreach($f in $payload){if(!$a.ContainsKey([IO.Path]::GetFileName($f.Relative))){throw 'SOURCE_EXTRA_SORTED_PAYLOAD'}}
 $pins=@(foreach($p in @($resolved,$g4,$original,$active,$windows,$ledger,$d4p,(Join-Path $root 'BlueLite\BlueLite_RequiredStagingApps.txt'))){[pscustomobject]@{Path=$p;SHA256=(Get-FileHash -LiteralPath $p).Hash}})
 [pscustomobject]@{Schema='BlueLite.OP36.SourceReceipt.v1';Status='PASS_PHYSICAL_SOURCE_ONLY';RunId=$RunId;Nonce=$Nonce;Root=$root;StartedUtc=$start.ToString('o');ObservedUtc=[datetimeoffset]::UtcNow.ToString('o');ParentArchiveSHA=$ArchiveSHA;Build=$s.UUP_BUILD;UUID=$wid;OriginalApps=$o.Count;ActiveApps=$a.Count;WindowsRecords=$w.Count;LedgerRecords=$seen.Count;G4Passes=$passes.Count;PhysicalQueue=$checked.ToArray();Pins=$pins;Plan=$plan;WindowsPayloadBytesVerified=$false;LicenseProvenance='HASH_RECORDED_NOT_QUEUE_AUTHENTICATED';RuntimeAuthority=$false}
}
