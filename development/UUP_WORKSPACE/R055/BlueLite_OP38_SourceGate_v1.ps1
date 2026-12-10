[CmdletBinding()]param(
 [Parameter(Mandatory)][ValidateSet('Parent','Sorted')][string]$Mode,
 [Parameter(Mandatory)][string]$Root,
 [Parameter(Mandatory)][string]$Archive,
 [Parameter(Mandatory)][string]$ArchiveSHA,
 [string]$ParentSHA
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'BlueLite_SourceBinding_R055_OP35B1_v1.ps1')
. (Join-Path $PSScriptRoot 'BlueLite_AppxStageGate_R055_OP34_v2.ps1')
. (Join-Path $PSScriptRoot 'BlueLite_RunSourceReceipt_R055_OP36_v1.ps1')
. (Join-Path $PSScriptRoot 'BlueLite_CompletePayloadReceipt_R055_OP37_v1.ps1')
function Save-New([string]$Path,[string]$Text){
 $b=[Text.UTF8Encoding]::new($false).GetBytes($Text)
 $s=[IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$s.Write($b,0,$b.Length)}finally{$s.Dispose()}
}
try {
 $r=[IO.Path]::GetFullPath($Root).TrimEnd([char]92)
 if($r -cne $Root -or $r.Length -gt 96 -or $r -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$'){throw 'OP38_ROOT'}
 for($n=Get-Item -LiteralPath $r -Force;$n;$n=$n.Parent){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'OP38_REPARSE'}}
 $l=Join-Path $r 'BlueLite_Logs'
 $u=Join-Path $r 'UUPs'
 $parent=Join-Path $l 'OP38.Parent.json'
 $pin=Join-Path $l 'OP38.Parent.sha256'
 $sorted=Join-Path $l 'OP38.Sorted.json'
 $sortedPin=Join-Path $l 'OP38.Sorted.sha256'
 $names=@('ResolvedUUP.json','OriginalUUP_ConvertConfig.ini','WindowsQueue.original.txt','AppsQueue.original.txt','AppsQueue.filtered.txt','SourceTriad.log.json','ResolveAppDependencies.log','ContentSHA1.log')
 Assert-BL35Hash $Archive $ArchiveSHA
 if($Mode -eq 'Parent'){
  foreach($n in @('M','S','ISOFOLDER')){if(Test-Path -LiteralPath (Join-Path $r $n)){throw "OP38_PREEXISTING $n"}}
  $z=[IO.Compression.ZipFile]::OpenRead($Archive)
  try{$launch=Get-BL36ZipMember $z 'uup_download_windows.cmd';$cfg=Get-BL36ZipMember $z 'ConvertConfig.ini'}finally{$z.Dispose()}
  Assert-BL35Hash (Join-Path $r 'uup_download_windows.cmd') $launch.SHA
  Assert-BL35Hash (Join-Path $l 'OriginalUUP_ConvertConfig.ini') $cfg.SHA
  $res=Get-Content -LiteralPath (Join-Path $l 'ResolvedUUP.json') -Raw|ConvertFrom-Json
  $id=Convert-BL35Uuid $res.UUP_ID
  $title=[regex]::Matches($launch.Text,'(?im)^title (26300\.\d+)_amd64_en-us_professional_([a-f0-9]{8}) download\s*$')
  if($title.Count -ne 1 -or $res.UUP_BUILD -cne $title[0].Groups[1].Value -or !$id.StartsWith($title[0].Groups[2].Value,[StringComparison]::OrdinalIgnoreCase) -or $res.UUP_ARCH -ine 'amd64' -or $res.UUP_PACK -ine 'en-us' -or $res.UUP_EDITION -ine 'professional'){throw 'OP38_SOURCE_PROFILE'}
  foreach($url in @($res.UUP_WINDOWS_URL,$res.UUP_APPS_URL)){if(!$launch.Text.Contains($url) -or (Convert-BL35Uuid ([regex]::Match($url,'[?&]id=([^&]+)').Groups[1].Value)) -cne $id){throw 'OP38_SOURCE_URL'}}
  if($res.SOURCE_LAUNCHER_SHA256 -cne $launch.SHA -or $res.SOURCE_CONFIG_SHA256 -cne $cfg.SHA){throw 'OP38_SOURCE_PIN'}
  $w=Read-BL35Queue (Join-Path $l 'WindowsQueue.original.txt')
  $a=Read-BL35Queue (Join-Path $l 'AppsQueue.filtered.txt')
  $o=Read-BL35Queue (Join-Path $l 'AppsQueue.original.txt')
  $d=Get-Content -LiteralPath (Join-Path $l 'SourceTriad.log.json') -Raw|ConvertFrom-Json
  if($d.status -cne 'SOURCE_TRIAD_D4_PASS' -or $d.build -cne $res.UUP_BUILD -or $d.count -ne $w.Count -or $d.guids -ne $w.Count){throw 'OP38_D4'}
  Assert-BL35Hash (Join-Path $l 'WindowsQueue.original.txt') $d.windows_queue_sha256
  foreach($n in @('List of files UUP.txt','File_renaming_script.cmd','SHA-1 checksums file.txt')){Assert-BL35Hash (Join-Path $r $n) $d.source_sha256.$n}
  $map=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
  foreach($n in $w.Keys){$map.Add($n,$w[$n])}
  foreach($n in $a.Keys){
   if(!$o.ContainsKey($n) -or $o[$n] -cne $a[$n]){throw 'OP38_APP_SUBSET'}
   if($map.ContainsKey($n)){if($map[$n] -cne $a[$n]){throw 'OP38_QUEUE_CONFLICT'}}else{$map.Add($n,$a[$n])}
  }
  $ledger=[IO.File]::ReadAllLines((Join-Path $l 'ContentSHA1.log'))
  if($ledger[0] -notmatch '^CONTENT_SHA1_PASS files=(\d+) bytes=(\d+)$' -or [int]$Matches[1] -ne $map.Count){throw 'OP38_LEDGER_HEADER'}
  $bytes=[long]$Matches[2]
  $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
  foreach($line in @($ledger|Select-Object -Skip 1)){
   if($line -notmatch '^PASS ([A-F0-9]{40}) (.+)$'){throw 'OP38_LEDGER_ROW'}
   $h=$Matches[1];$n=$Matches[2];if(!$seen.Add($n) -or !$map.ContainsKey($n) -or $map[$n] -cne $h){throw 'OP38_LEDGER_MISMATCH'}
  }
  if($seen.Count -ne $map.Count){throw 'OP38_LEDGER_COUNT'}
  $rows=@(foreach($n in @($map.Keys|Sort-Object)){
   $h=Get-BL37DualDigest (Join-Path $u $n)
   if($h.SHA1 -cne $map[$n]){throw "OP38_PAYLOAD $n"}
   [pscustomobject]@{Name=$n;SHA1=$h.SHA1;SHA256=$h.SHA256;Bytes=$h.Bytes}
  })
  if([long](($rows|Measure-Object Bytes -Sum).Sum) -ne $bytes){throw 'OP38_LEDGER_BYTES'}
  $pins=@(foreach($n in $names){$p=Join-Path $l $n;[pscustomobject]@{Path=$p;SHA256=(Get-FileHash -LiteralPath $p).Hash}})
  $v=[ordered]@{Schema='BlueLite.OP38.Parent.v1';Root=$r;RunId=[guid]::NewGuid().ToString('N');Nonce=[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(16));UTC=[datetimeoffset]::UtcNow.ToString('o');ArchiveSHA=$ArchiveSHA;UUID=$id;Build=$res.UUP_BUILD;Pins=$pins;Rows=$rows;Bytes=$bytes;RuntimeAuthority=$false}
  Save-New $parent ($v|ConvertTo-Json -Depth 10)
  Save-New $pin ((Get-FileHash -LiteralPath $parent).Hash)
 }else{
  Assert-BL35Hash $parent $ParentSHA
  $v=Get-Content -LiteralPath $parent -Raw|ConvertFrom-Json
  if($v.Schema -cne 'BlueLite.OP38.Parent.v1' -or $v.Root -cne $r -or $v.ArchiveSHA -cne $ArchiveSHA -or $v.RuntimeAuthority){throw 'OP38_PARENT_BINDING'}
  foreach($p in $v.Pins){Assert-BL35Hash $p.Path $p.SHA256}
  $s=Get-BL36SourceReceipt -Stage $r -OriginalArchive $Archive -ArchiveSHA $ArchiveSHA -RunId $v.RunId -Nonce $v.Nonce
  if($s.UUID -cne $v.UUID -or $s.Build -cne $v.Build -or $s.LedgerRecords -ne $v.Rows.Count){throw 'OP38_SORTED_SOURCE'}
  foreach($a in $s.PhysicalQueue){$row=@($v.Rows|Where-Object Name -ieq $a.Name);if($row.Count -ne 1 -or $row[0].SHA1 -cne $a.SHA1 -or $row[0].SHA256 -cne $a.SHA256){throw 'OP38_SORTED_BYTES'}}
  if(Test-Path -LiteralPath $sorted){
   # A later install-image pass must not silently replace the first sorted plan.
   Assert-BL35Hash $sorted ([IO.File]::ReadAllText($sortedPin))
   $old=Get-Content -LiteralPath $sorted -Raw|ConvertFrom-Json
   if($old.ParentSHA -cne $ParentSHA -or $old.Source.RunId -cne $v.RunId){throw 'OP38_SORTED_PARENT'}
   $x=@($old.Source.Plan.Files|ForEach-Object{"$($_.Relative)|$($_.SHA256)"}|Sort-Object)
   $y=@($s.Plan.Files|ForEach-Object{"$($_.Relative)|$($_.SHA256)"}|Sort-Object)
   if($x.Count -ne $y.Count -or @(Compare-Object $x $y -CaseSensitive).Count){throw 'OP38_SORTED_CHANGED'}
  }else{
   Save-New $sorted ([ordered]@{Schema='BlueLite.OP38.Sorted.v1';ParentSHA=$ParentSHA;Source=$s}|ConvertTo-Json -Depth 15)
   Save-New $sortedPin ((Get-FileHash -LiteralPath $sorted).Hash)
  }
 }
 exit 0
}catch{[Console]::Error.WriteLine($_.Exception.Message);exit 70}
