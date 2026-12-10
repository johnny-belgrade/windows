# Source-only historical evidence contract. Never authorizes servicing.
Set-StrictMode -Version Latest
function Assert-BL35Hash([string]$Path,[string]$Expected) {
    if($Expected -cnotmatch '^[A-F0-9]{64}$' -or !(Test-Path -LiteralPath $Path -PathType Leaf)){throw 'BIND_FILE_OR_PIN'}
    $f=Get-Item -LiteralPath $Path -Force
    for($n=$f;$null -ne $n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){
        if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'BIND_REPARSE'}
    }
    if((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -cne $Expected){throw 'BIND_SHA'}
}
function Convert-BL35Uuid([string]$Value) {
    $g=[guid]::Empty
    if(![guid]::TryParseExact($Value,'D',[ref]$g) -or $g -eq [guid]::Empty){throw 'BIND_UUID_FORMAT'}
    $g.ToString('D')
}
function Read-BL35Queue([string]$Path) {
    $rows=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
    $name=$null
    foreach($line in [IO.File]::ReadAllLines($Path)){
        if($line -match '^\s*out=(.+)$'){
            if($null -ne $name){throw 'BIND_QUEUE_INCOMPLETE'}
            $name=$Matches[1]
            if($name -notmatch '^[A-Za-z0-9_.-]+$' -or $name.Contains('..')){throw 'BIND_QUEUE_NAME'}
        }elseif($line -match '^\s*checksum=sha-1=([a-fA-F0-9]{40})\s*$'){
            if($null -eq $name -or !$rows.TryAdd($name,$Matches[1].ToUpperInvariant())){throw 'BIND_QUEUE_DUPLICATE_OR_ORPHAN'}
            $name=$null
        }elseif($line -match '^\s*(out|checksum)='){throw 'BIND_QUEUE_RECORD'}
    }
    if($null -ne $name -or !$rows.Count){throw 'BIND_QUEUE_INCOMPLETE'}
    return ,$rows
}
function Test-BL35HistoricalSourceBinding {
    param([string]$InspectReceipt,[string]$InspectSHA,[string]$Resolved,[string]$ResolvedSHA,
      [string]$G4,[string]$G4SHA,[string]$OriginalApps,[string]$OriginalAppsSHA,
      [string]$FilteredApps,[string]$FilteredAppsSHA,[string]$Ledger,[string]$LedgerSHA)
    Assert-BL35Hash $InspectReceipt $InspectSHA
    $i=Get-Content -LiteralPath $InspectReceipt -Raw|ConvertFrom-Json
    if($i.Schema -cne 'BlueLite.OP45.SourceOnly.OriginalUUPdump.v1' -or $i.Status -cne 'SOURCE_ONLY_FACTORY_AND_ORIGINAL_D4_PASS' -or $i.FactoryExit -ne 0 -or $i.SourceD4GateExit -ne 0){throw 'BIND_INSPECT_STATUS'}
    Assert-BL35Hash $i.OriginalArchive $i.OriginalArchiveSHA256
    if(@($i.OriginalThreeDocs).Count -ne 3){throw 'BIND_TRIAD'}
    foreach($f in $i.OriginalThreeDocs){Assert-BL35Hash $f.OriginalPath $f.SHA256;if((Get-Item -LiteralPath $f.OriginalPath).Length -ne $f.Bytes){throw 'BIND_TRIAD_BYTES'}}
    Assert-BL35Hash $i.OriginalQueuePath $i.WindowsQueueSHA256
    Assert-BL35Hash $Resolved $ResolvedSHA
    $s=Get-Content -LiteralPath $Resolved -Raw|ConvertFrom-Json
    $uuid=Convert-BL35Uuid $s.UUP_ID
    if($uuid -cne (Convert-BL35Uuid $i.OriginalUUID)){throw 'BIND_UUID_MISMATCH'}
    if($s.UUP_BUILD -notmatch '^26300\.\d+$' -or $s.UUP_BUILD -cne $i.Build -or $s.UUP_ARCH -ine 'amd64' -or $s.UUP_PACK -ine 'en-us' -or $s.UUP_EDITION -ine 'professional'){throw 'BIND_PROFILE'}
    Assert-BL35Hash $G4 $G4SHA
    Assert-BL35Hash $OriginalApps $OriginalAppsSHA
    Assert-BL35Hash $FilteredApps $FilteredAppsSHA
    Assert-BL35Hash $Ledger $LedgerSHA
    $o=Read-BL35Queue $OriginalApps
    $a=Read-BL35Queue $FilteredApps
    $l=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
    $lines=[IO.File]::ReadAllLines($Ledger)
    if($lines[0] -notmatch '^CONTENT_SHA1_PASS files=(\d+) bytes=(\d+)$'){throw 'BIND_LEDGER_HEADER'}
    $count=[int]$Matches[1]
    foreach($line in @($lines|Select-Object -Skip 1)){
        if($line -notmatch '^PASS ([A-F0-9]{40}) (.+)$' -or !$l.TryAdd($Matches[2],$Matches[1])){throw 'BIND_LEDGER_ROW'}
    }
    if($l.Count -ne $count){throw 'BIND_LEDGER_COUNT'}
    foreach($n in $a.Keys){if(!$o.ContainsKey($n) -or $o[$n] -cne $a[$n] -or !$l.ContainsKey($n) -or $l[$n] -cne $a[$n]){throw 'BIND_QUEUE_CLOSURE'}}
    $g=[IO.File]::ReadAllLines($G4)
    if($g[0] -cne 'BlueLite v1.0 AppX dependency closure'){throw 'BIND_G4_HEADER'}
    foreach($line in @("Original Apps queue records: $($o.Count)","Final Apps queue records: $($a.Count)",'Unresolved external/system dependencies: 0','UNRESOLVED (no matching Apps-queue payload):')){
        if(@($g|Where-Object{$_ -ceq $line}).Count -ne 1){throw 'BIND_G4_COUNTS'}
    }
    $p=@($g|Where-Object{$_ -match '^PASS \d+: manifests=\d+, identities=\d+, activeRecords=\d+$'})
    if(!$p.Count -or @($g|Where-Object{$_ -ceq "Passes: $($p.Count)"}).Count -ne 1 -or $p[-1] -notmatch "^PASS $($p.Count): manifests=\d+, identities=\d+, activeRecords=$($a.Count)$"){throw 'BIND_G4_FINAL_PASS'}
    $u=[Array]::IndexOf($g,'UNRESOLVED (no matching Apps-queue payload):')
    if(@($g|Select-Object -Skip ($u+1)|Where-Object{! [string]::IsNullOrWhiteSpace($_)}).Count){throw 'BIND_G4_UNRESOLVED_TAIL'}
    [pscustomobject]@{Status='PASS_HISTORICAL_SOURCE_BINDING_ONLY';Build=$s.UUP_BUILD;UUID=$uuid;OriginalApps=$o.Count;FilteredApps=$a.Count;Ledger=$l.Count;G4Passes=$p.Count;RuntimeAuthority=$false;ImageRuntime='NOT_RUN'}
}
