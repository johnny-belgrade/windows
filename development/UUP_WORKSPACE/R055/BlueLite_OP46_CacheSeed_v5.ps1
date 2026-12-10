# BlueLite dynamic optional source cache; only copies authenticated original source bytes.
[CmdletBinding()]param(
 [ValidateSet('Audit','Seed','Bootstrap')][string]$Mode='Audit',
 [ValidateSet('Apps','Windows')][string]$Kind='Windows',
 [Parameter(Mandatory)][string]$CacheManifest,
 [Parameter(Mandatory)][string]$OriginalVendorZipSHA256,
 [string]$OfficialQueueFile='',
 [string]$ActiveQueueFile='',
 [string]$UUPDirectory='',
 [string]$Logs=(Join-Path $PSScriptRoot 'BlueLite_Logs'),
 [switch]$FullHash
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$id='R055_OP29_CACHE_'+$Mode+'_'+$Kind+'_'+[guid]::NewGuid().ToString('N')
$receipt=Join-Path $Logs ($id+'_Receipt.json')
$log=[ordered]@{Schema='BlueLite.OriginalVendorSourceSHA1Cache.Receipt.v2';RunId=$id;PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');Mode=$Mode;Kind=$Kind;Status='HOLD';OriginalVendorZipSHA256=$OriginalVendorZipSHA256;ManifestSHA256='';OriginalRows=0;ActiveRows=0;SourceRows=0;AvailableRows=0;SourceFullSHA1Rehashed=0;FilesSeeded=0;AlreadyMatched=0;BytesCopied=0L;MissingCacheCanDownload=0;QueueModified=$false;ImageModified=$false;OriginalFilesModified=$false;Reason='NOT_RUN';Items=@()}
function Need([bool]$ok,[string]$why){if(!$ok){throw $why}}
function HashFile([string]$p,[string]$algorithm='SHA256'){(Get-FileHash -LiteralPath $p -Algorithm $algorithm).Hash}
function SafeLeaf([string]$n){
 return ($n -match '^[A-Za-z0-9_~.+() -]+$' -and $n -ceq [IO.Path]::GetFileName($n) -and !$n.Contains('..') -and $n.TrimEnd(' ','.') -ceq $n -and $n -notmatch '^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)')
}
function PlainPath([string]$p,[bool]$directory=$false){
 Need ([IO.Path]::IsPathFullyQualified($p) -and $p -notmatch '[/:].*:' -and $p -notmatch '(?:^|[\\/])\.\.?(?:[\\/]|$)' -and $p -notmatch '[*?"<>|]') 'CACHE_UNSAFE_PATH'
 $full=[IO.Path]::GetFullPath($p)
 Need ($full.StartsWith('C:\work\_UUP\',[StringComparison]::OrdinalIgnoreCase)) 'CACHE_PATH_OUTSIDE_UUP'
 $node=if($directory){[IO.DirectoryInfo]::new($full)}else{[IO.FileInfo]::new($full)}
 while($null -ne $node){
  if($node.Exists){Need (($node.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) 'CACHE_PATH_REPARSE'}
  else {
   $item=Get-Item -LiteralPath $node.FullName -Force -ErrorAction SilentlyContinue
   if($null -ne $item){Need (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) 'CACHE_PATH_REPARSE'}
  }
  $node=if($node -is [IO.FileInfo]){$node.Directory}else{$node.Parent}
 }
 return $full
}
function Queue([string]$p){
 $p=PlainPath ([IO.Path]::GetFullPath($p))
 Need ([IO.File]::Exists($p)) 'CACHE_QUEUE_MISSING'
 $body=[IO.File]::ReadAllText($p)
 Need ($body.Length -gt 0 -and $body.Length -lt 10000000 -and $body -notmatch '(?i)<html|#UUPDUMP_ERROR') 'CACHE_QUEUE_FORMAT'
 $m=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
 $name='';$sha='';$started=$false
 foreach($line in $body -split '\r?\n'){
  if($line -match '^\s*https?://'){
   if($started){Need ($name -and $sha -and $m.TryAdd($name,$sha)) 'CACHE_QUEUE_RECORD'}
   $started=$true;$name='';$sha=''
  }elseif($line -match '^\s*out=(.+?)\s*$'){
   Need ($started -and !$name) 'CACHE_QUEUE_RECORD';$name=$Matches[1].Trim()
   Need (SafeLeaf $name) 'CACHE_QUEUE_NAME'
  }elseif($line -match '^\s*checksum=sha-1=([a-fA-F0-9]{40})\s*$'){
   Need ($started -and !$sha) 'CACHE_QUEUE_RECORD';$sha=$Matches[1].ToUpperInvariant()
  }elseif($line.Trim() -and $line -notmatch '^\s*#' -and $line -notmatch '^\s*(?:dir|header|user-agent|max-connection-per-server|split|continue|check-integrity)='){
   throw 'CACHE_QUEUE_LINE'
  }
 }
 Need ($started -and $name -and $sha -and $m.TryAdd($name,$sha)) 'CACHE_QUEUE_RECORD'
 return $m
}
function MapDigest($map){
 $keys=[string[]]@($map.Keys|ForEach-Object{$_.ToLowerInvariant()})
 [Array]::Sort($keys,[StringComparer]::Ordinal)
 $lines=foreach($key in $keys){$key+'='+$map[$key]}
 [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes(($lines -join ([string][char]10)))))
}
function NewReceipt {
 $safe=PlainPath ([IO.Path]::GetFullPath($Logs)) $true
 [void][IO.Directory]::CreateDirectory($safe)
 $b=[Text.UTF8Encoding]::new($false).GetBytes(($log|ConvertTo-Json -Depth 12)+[Environment]::NewLine)
 $f=[IO.File]::Open($receipt,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
 Write-Output ('OP29_CACHE_'+$log.Status+' RECEIPT='+$receipt+' SHA256='+(HashFile $receipt))
}
function CopyVerified([string]$src,[string]$dest,[long]$bytes,[string]$sha,[string]$algorithm){
 $dest=PlainPath $dest
 if(Test-Path -LiteralPath $dest){
  Need ([IO.File]::Exists($dest) -and (Get-Item -LiteralPath $dest).Length -eq $bytes -and (HashFile $dest $algorithm) -eq $sha) 'CACHE_EXISTING_DESTINATION_CONFLICT'
  $log.AlreadyMatched++;return 'AlreadyMatched'
 }
 if(![IO.File]::Exists($src)){$log.MissingCacheCanDownload++;return 'MissingSource'}
 $src=PlainPath $src
 Need ((Get-Item -LiteralPath $src).Length -eq $bytes -and (HashFile $src $algorithm) -eq $sha) 'CACHE_SOURCE_BYTES_OR_HASH_CHANGED'
 Need ([IO.DriveInfo]::new('C').AvailableFreeSpace -gt $bytes+1073741824L) 'CACHE_DISK_MARGIN'
 $tmp=$dest+'.blcache-'+[guid]::NewGuid().ToString('N')+'.partial'
 [IO.File]::Copy($src,$tmp,$false)
 Need ((Get-Item -LiteralPath $tmp).Length -eq $bytes -and (HashFile $tmp $algorithm) -eq $sha) 'CACHE_COPIED_BYTES_OR_HASH_CHANGED'
 [IO.File]::Move($tmp,$dest,$false)
 Need ((HashFile $dest $algorithm) -eq $sha) 'CACHE_PUBLISHED_BYTES_CHANGED'
 $log.FilesSeeded++;$log.BytesCopied+=$bytes;return 'Copied'
}
try{
 Need ($PSVersionTable.PSVersion.Major -ge 7) 'CACHE_PS7_REQUIRED'
 $CacheManifest=PlainPath ([IO.Path]::GetFullPath($CacheManifest))
 $log.ManifestSHA256=HashFile $CacheManifest
 if($Mode -ne 'Audit'){
  Need ($env:BLUELITE_OP29_CACHE_MANIFEST_SHA256 -and $env:BLUELITE_OP29_CACHE_MANIFEST_SHA256 -ceq $log.ManifestSHA256) 'CACHE_PARENT_MANIFEST_PIN'
 }
 $m=Get-Content -LiteralPath $CacheManifest -Raw|ConvertFrom-Json -Depth 16
 Need ($m.schema -ceq 'BlueLite.OriginalVendorSourceSHA1Cache.v2') 'CACHE_SCHEMA'
 Need ($OriginalVendorZipSHA256 -match '^[A-Fa-f0-9]{64}$' -and $m.sourceZipSHA -eq $OriginalVendorZipSHA256) 'CACHE_VENDOR_IDENTITY'
 Need ($m.converterArchiveSHA -match '^[A-Fa-f0-9]{64}$' -and $m.converterExtractSHA -match '^[A-Fa-f0-9]{64}$') 'CACHE_CONVERTER_IDENTITY'
 $w=Queue $m.windowsCatalogPath;$a=Queue $m.appsCatalogPath
 Need ((MapDigest $w) -ceq $m.windowsIdentitySHA256 -and (MapDigest $a) -ceq $m.appsIdentitySHA256) 'CACHE_CATALOG_DIGEST'
 $rows=@($m.sourceFiles)
 Need ($null -ne $m.sourceFiles -and $rows.Count -eq $m.sourceCount) 'CACHE_DECLARED_COUNT'
 $map=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
 $sum=0L
 foreach($row in $rows){
  $n=[string]$row.name;$sha=[string]$row.sourceSHA1;$p=PlainPath ([string]$row.sourcePath)
  Need ((SafeLeaf $n) -and [IO.Path]::GetFileName($p) -ieq $n -and $sha -match '^[A-Fa-f0-9]{40}$' -and [long]$row.bytes -gt 0) 'CACHE_ROW'
  $hw=$w.ContainsKey($n);$ha=$a.ContainsKey($n)
  Need ($hw -or $ha) 'CACHE_ROW_FOREIGN'
  if($hw){Need ($w[$n] -eq $sha) 'CACHE_ROW_WINDOWS_SHA'}
  if($ha){Need ($a[$n] -eq $sha) 'CACHE_ROW_APPS_SHA'}
  $role=if($hw -and $ha){'Both'}elseif($hw){'Windows'}else{'Apps'}
  Need ($row.role -ceq $role) 'CACHE_ROW_ROLE'
  Need ($map.TryAdd($n,$row)) 'CACHE_ROW_DUPLICATE'
  $sum+=[long]$row.bytes
  if([IO.File]::Exists($p)){
   Need ((Get-Item -LiteralPath $p).Length -eq [long]$row.bytes) 'CACHE_SOURCE_SIZE'
   $log.AvailableRows++
   if($FullHash){Need ((HashFile $p 'SHA1') -eq $sha) 'CACHE_SOURCE_SHA1';$log.SourceFullSHA1Rehashed++}
  }
 }
 Need ($sum -eq [long]$m.sourceBytes) 'CACHE_DECLARED_BYTES'
 $log.SourceRows=$map.Count
 if($Mode -eq 'Bootstrap'){
  Need ([bool]$env:BLUELITE_VERIFIED_STAGE) 'CACHE_OWNED_STAGE'
  $stage=PlainPath $env:BLUELITE_VERIFIED_STAGE $true
  Need ([IO.Path]::GetFileName($stage) -like 'BlueLite_Stage_v11_3_*') 'CACHE_OWNED_STAGE'
  $destRoot=PlainPath (Join-Path $stage 'files') $true
  Need ([IO.Directory]::Exists($destRoot)) 'CACHE_BOOTSTRAP_FILES_DIRECTORY'
  $descriptor=Join-Path $destRoot 'converter_windows'
  $txt=[IO.File]::ReadAllText($descriptor)
  $d=@{}
  foreach($match in [regex]::Matches($txt,'(?im)^\s*out=([^\r\n]+)\r?\n\s*checksum=sha-256=([a-f0-9]{64})')){
   $d.Add($match.Groups[1].Value.Trim(),$match.Groups[2].Value.ToUpperInvariant())
  }
  Need ($d.Count -eq 2 -and $d['7zr.exe'] -eq $m.converterExtractSHA -and $d['uup-converter-wimlib.7z'] -eq $m.converterArchiveSHA) 'CACHE_BOOTSTRAP_DESCRIPTOR_IDENTITY'
  $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
  foreach($row in @($m.converterFiles)){
   $n=[string]$row.name
   Need ($d.ContainsKey($n) -and $seen.Add($n) -and $row.sha256 -eq $d[$n] -and [long]$row.bytes -gt 0) 'CACHE_BOOTSTRAP_ROW'
   $src=PlainPath ([string]$row.sourcePath)
   Need ([IO.Path]::GetFileName($src) -ieq $n) 'CACHE_BOOTSTRAP_NAME'
   $result=CopyVerified $src (Join-Path $destRoot $n) ([long]$row.bytes) $d[$n] 'SHA256'
   $log.Items+=@([pscustomobject]@{Name=$n;Result=$result})
  }
 }else{
  $original=Queue $OfficialQueueFile;$active=Queue $ActiveQueueFile
  $expected=if($Kind -eq 'Windows'){$m.windowsIdentitySHA256}else{$m.appsIdentitySHA256}
  Need ((MapDigest $original) -ceq $expected) 'CACHE_LIVE_ORIGINAL_IDENTITY'
  if($Kind -eq 'Windows'){Need ($active.Count -eq $original.Count) 'CACHE_WINDOWS_QUEUE_PRUNED'}
  foreach($n in $active.Keys){Need ($original.ContainsKey($n) -and $original[$n] -eq $active[$n]) 'CACHE_ACTIVE_FOREIGN_OR_CHANGED'}
  $log.OriginalRows=$original.Count;$log.ActiveRows=$active.Count
  $destRoot=''
  if($Mode -eq 'Seed'){
   Need ($env:BLUELITE_VERIFIED_STAGE -and [IO.Path]::GetFileName($env:BLUELITE_VERIFIED_STAGE) -like 'BlueLite_Stage_v11_3_*') 'CACHE_OWNED_STAGE'
   $destRoot=PlainPath ([IO.Path]::GetFullPath($UUPDirectory)) $true
   Need ($destRoot -ieq (Join-Path $env:BLUELITE_VERIFIED_STAGE 'UUPs') -and [IO.Directory]::Exists($destRoot)) 'CACHE_OWNED_DESTINATION'
  }
  foreach($n in $active.Keys){
   if(!$map.ContainsKey($n)){$log.MissingCacheCanDownload++;continue}
   $row=$map[$n]
   Need ($row.role -in @($Kind,'Both') -and $row.sourceSHA1 -eq $active[$n]) 'CACHE_ACTIVE_ROW_IDENTITY'
   if($Mode -eq 'Seed'){
    $result=CopyVerified (PlainPath ([string]$row.sourcePath)) (Join-Path $destRoot $n) ([long]$row.bytes) $active[$n] 'SHA1'
    $log.Items+=@([pscustomobject]@{Name=$n;Result=$result})
   }elseif(![IO.File]::Exists($row.sourcePath)){$log.MissingCacheCanDownload++}
  }
 }
 $log.Status=if($Mode -eq 'Audit'){'PASS_SOURCE_CACHE_AUDIT_NO_COPY'}else{'PASS_SOURCE_CACHE_VERIFIED_COPY'}
 $log.Reason='EXACT_ORIGINAL_SOURCE_IDENTITIES_RETAINED'
 NewReceipt
 exit 0
}catch{
 $log.Reason=$_.Exception.Message
 try{NewReceipt}catch{Write-Output ('OP29_CACHE_RECEIPT_HOLD '+$_.Exception.Message)}
 Write-Output ('OP29_CACHE_HOLD '+$log.Reason)
 exit 17
}
