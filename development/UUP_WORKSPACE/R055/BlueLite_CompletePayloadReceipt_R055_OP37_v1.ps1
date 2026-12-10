# Read-only full source verification. Never authorizes native servicing.
Set-StrictMode -Version Latest
function Get-BL37DualDigest([string]$Path) {
 $f=Get-Item -LiteralPath $Path -Force -ErrorAction Stop
 if($f -isnot [IO.FileInfo]){throw 'FULL_NOT_FILE'}
 for($n=$f;$null -ne $n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'FULL_REPARSE'}}
 $a=[Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA1)
 $b=[Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA256)
 $s=[IO.File]::Open($f.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
 try{
  $len=$s.Length;$buf=[byte[]]::new(4194304);$total=[long]0
  while(($n=$s.Read($buf,0,$buf.Length)) -gt 0){$a.AppendData($buf,0,$n);$b.AppendData($buf,0,$n);$total+=$n}
  if($total -ne $len -or $s.Length -ne $len){throw 'FULL_LENGTH_CHANGED'}
  [pscustomobject]@{Path=$f.FullName;Bytes=$total;SHA1=[Convert]::ToHexString($a.GetHashAndReset());SHA256=[Convert]::ToHexString($b.GetHashAndReset())}
 }finally{$s.Dispose();$a.Dispose();$b.Dispose()}
}
function Get-BL37CompletePayloadReceipt {
 param([string]$ReceiptPath,[string]$ReceiptSHA,[string]$Stage,[string]$PayloadRoot,[string]$OriginalArchive,[string]$ArchiveSHA,[string]$PriorRun,[string]$PriorNonce,[string]$RunId,[string]$Nonce)
 $root=[IO.Path]::GetFullPath($PayloadRoot).TrimEnd([char]92)
 if($root -ine $PayloadRoot -or !$root.StartsWith('C:\work\',[StringComparison]::OrdinalIgnoreCase) -or $RunId -notmatch '^[0-9a-f]{32}$' -or $Nonce -cnotmatch '^[A-F0-9]{32}$' -or $RunId -ceq $PriorRun -or $Nonce -ceq $PriorNonce){throw 'FULL_RUN_SCOPE'}
 $start=[datetimeoffset]::UtcNow
 $verified=Get-BL36RevalidatedPlan -ReceiptPath $ReceiptPath -ReceiptSHA $ReceiptSHA -Stage $Stage -OriginalArchive $OriginalArchive -ArchiveSHA $ArchiveSHA -RunId $PriorRun -Nonce $PriorNonce
 $prior=Get-Content -LiteralPath $ReceiptPath -Raw|ConvertFrom-Json
 if($prior.Origin -ine $root){throw 'FULL_ORIGIN_BINDING'}
 foreach($entry in $prior.Copied){
  $p=Join-Path $root $entry.Relative
  Assert-BL35Hash $p $entry.SHA256
  if((Get-Item -LiteralPath $p).Length -ne $entry.Bytes){throw 'FULL_ORIGIN_SIZE'}
 }
 $logs=Join-Path $root 'BlueLite_Logs';$u=Join-Path $root 'UUPs'
 $w=Read-BL35Queue (Join-Path $logs 'WindowsQueue.original.txt')
 $a=Read-BL35Queue (Join-Path $logs 'AppsQueue.filtered.txt')
 $map=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($n in $w.Keys){$map.Add($n,[pscustomobject]@{Path=(Join-Path $u $n);SHA1=$w[$n];Windows=$true;Apps=$false})}
 foreach($row in $verified.PhysicalQueue){
  $rel=[IO.Path]::GetRelativePath($Stage,$row.Path)
  if($rel.StartsWith('..') -or [IO.Path]::IsPathRooted($rel)){throw 'FULL_APP_PATH'}
  $p=Join-Path $root $rel
  if(!$a.ContainsKey($row.Name) -or $a[$row.Name] -cne $row.SHA1){throw 'FULL_APPS_QUEUE'}
  if($map.ContainsKey($row.Name)){
   $v=$map[$row.Name]
   if($v.Path -ine $p -or $v.SHA1 -cne $row.SHA1){throw 'FULL_SHARED_CONFLICT'}
   $v.Apps=$true
  }else{$map.Add($row.Name,[pscustomobject]@{Path=$p;SHA1=$row.SHA1;Windows=$false;Apps=$true})}
 }
 if($map.Count -ne $verified.LedgerRecords){throw 'FULL_LEDGER_CARDINALITY'}
 $rows=[Collections.Generic.List[object]]::new()
 foreach($n in @($map.Keys|Sort-Object)){
  $entry=$map[$n];$dig=Get-BL37DualDigest $entry.Path
  if($dig.SHA1 -cne $entry.SHA1){throw "FULL_PAYLOAD_SHA1 $n"}
  $rows.Add([pscustomobject]@{Name=$n;Path=$dig.Path;Bytes=$dig.Bytes;SHA1=$dig.SHA1;SHA256=$dig.SHA256;Windows=$entry.Windows;Apps=$entry.Apps})
 }
 $head=[IO.File]::ReadLines((Join-Path $logs 'ContentSHA1.log'))|Select-Object -First 1
 if($head -notmatch '^CONTENT_SHA1_PASS files=(\d+) bytes=(\d+)$'){throw 'FULL_LEDGER_HEADER'}
 $count=[int]$Matches[1];$bytes=[long]$Matches[2]
 $actual=[long](($rows.ToArray()|Measure-Object Bytes -Sum).Sum)
 if($count -ne $rows.Count -or $bytes -ne $actual){throw 'FULL_LEDGER_TOTAL'}
 [pscustomobject]@{Schema='BlueLite.OP37.CompletePayload.v1';Status='PASS_COMPLETE_HISTORICAL_PAYLOAD_REHASH';RunId=$RunId;Nonce=$Nonce;StartedUtc=$start.ToString('o');ObservedUtc=[datetimeoffset]::UtcNow.ToString('o');PriorReceiptSHA=$ReceiptSHA;ParentArchiveSHA=$ArchiveSHA;Build=$verified.Build;UUID=$verified.UUID;PayloadRoot=$root;AnalysisStage=$Stage;WindowsRecords=$w.Count;AppsRecords=$a.Count;UniqueFiles=$rows.Count;Bytes=$actual;Rows=$rows.ToArray();SourceRole='EXISTING_HISTORICAL_PAYLOAD_FRESH_BYTE_REHASH';WindowsPayloadBytesVerified=$true;RuntimeAuthority=$false;NativeConversion='NOT_RUN'}
}
