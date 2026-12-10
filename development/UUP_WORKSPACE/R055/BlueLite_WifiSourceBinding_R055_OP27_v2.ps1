# R055 OP26: pure source-binding and final retention gate; no import-time mutation.
function Read-BlueLiteWifiSourceBinding {
    param([Parameter(Mandatory)][string]$StageRoot,
          [Parameter(Mandatory)][string]$LogRoot,
          [Parameter(Mandatory)][string]$ActualBuild)
    $ErrorActionPreference='Stop'
    $resolvedPath=Join-Path $LogRoot 'ResolvedUUP.json'
    $triadPath=Join-Path $LogRoot 'SourceTriad.log.json'
    $precutPath=Join-Path $LogRoot 'SourcePrecutDecision.json'
    $queuePath=Join-Path $LogRoot 'WindowsQueue.original.txt'
    $resolved=Get-Content -LiteralPath $resolvedPath -Raw|ConvertFrom-Json
    $triad=Get-Content -LiteralPath $triadPath -Raw|ConvertFrom-Json
    $precut=Get-Content -LiteralPath $precutPath -Raw|ConvertFrom-Json
    if($ActualBuild -notmatch '^26300\.[0-9]+$' -or $resolved.UUP_BUILD -cne $ActualBuild -or
       $resolved.BUILD_FAMILY -cne '26300' -or $resolved.UUP_ARCH -ine 'amd64' -or
       $resolved.UUP_EDITION -ine 'professional' -or $resolved.UUP_PACK -ine 'en-us' -or
       $resolved.UUP_ID -notmatch '^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}(?:_rev\.\d+)?$'){
        throw 'WIFI_BIND_RESOLVED_PROFILE'
    }
    $launcher=Join-Path $LogRoot 'OriginalUUP_uup_download_windows.cmd'
    if($resolved.SOURCE_LAUNCHER_SHA256 -notmatch '^[a-fA-F0-9]{64}$' -or
        (Get-FileHash -LiteralPath $launcher).Hash -ine $resolved.SOURCE_LAUNCHER_SHA256){
        throw 'WIFI_BIND_ORIGINAL_LAUNCHER_HASH'
    }
    $launcherText=[IO.File]::ReadAllText($launcher)
    if($launcherText -notmatch ('(?i)[?&]id='+[regex]::Escape([string]$resolved.UUP_ID)+'(?:&|["\s]|$)')){
        throw 'WIFI_BIND_ORIGINAL_UUID'
    }
    $queueHash=(Get-FileHash -LiteralPath $queuePath).Hash
    if($triad.schema -cne 'BlueLite.SourceTriad.v6.1' -or $triad.status -cne 'SOURCE_TRIAD_D4_PASS' -or
       $triad.build -cne $ActualBuild -or $triad.windows_queue_sha256 -ine $queueHash -or
       [int]$triad.count -lt 10 -or [int]$triad.guids -ne [int]$triad.count){
        throw 'WIFI_BIND_D4_RECEIPT'
    }
    $props=@($triad.source_sha256.PSObject.Properties)
    if($props.Count -ne 3){throw 'WIFI_BIND_TRIAD_COUNT'}
    foreach($property in $props){
        $n=[string]$property.Name
        if($n -ne [IO.Path]::GetFileName($n) -or $n -match '[\\/:*?"<>|]' -or $n.Contains('..') -or
           $property.Value -notmatch '^[a-fA-F0-9]{64}$' -or
           (Get-FileHash -LiteralPath (Join-Path $StageRoot $n)).Hash -ine $property.Value){
            throw 'WIFI_BIND_TRIAD_HASH'
        }
    }
    if($precut.schema -cne 'BlueLite.SourcePrecutDecision.v1' -or
       $precut.status -cne 'SOURCE_PRECUT_CLASSIFIED_KEEP_UNTIL_CLOSURE' -or
       $precut.windows_queue_sha256 -ine $queueHash -or
       $precut.source_win_queue_modified -isnot [bool] -or $precut.source_win_queue_modified -or
       $null -eq $precut.source_windows_omissions_authorized -or [int]$precut.source_windows_omissions_authorized -ne 0 -or
       [int]$precut.Windows_queue_rows -ne [int]$triad.count -or
       [int]$precut.source_triad_verified_count -ne [int]$triad.count){
        throw 'WIFI_BIND_PRECUT_RECEIPT'
    }
    $map=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
    $name='';$sha='';$started=$false
    foreach($line in [IO.File]::ReadAllLines($queuePath)){
        if($line -match '^\s*https?://'){
            if($started){
                if(!$name -or !$sha -or !$map.TryAdd($name,$sha)){throw 'WIFI_BIND_D4_RECORD'}
            }
            $started=$true;$name='';$sha=''
        }elseif($line -match '^\s*out=(.+?)\s*$'){
            if(!$started -or $name){throw 'WIFI_BIND_D4_RECORD'}
            $name=$Matches[1].Trim().Trim('"')
            if(!$name -or $name -ne [IO.Path]::GetFileName($name) -or $name -match '[\\/:*?"<>|]' -or $name.Contains('..') -or $name.TrimEnd('.',' ') -cne $name){throw 'WIFI_BIND_D4_NAME'}
        }elseif($line -match '^\s*checksum=sha-1=([a-fA-F0-9]{40})\s*$'){
            if(!$started -or $sha){throw 'WIFI_BIND_D4_RECORD'}
            $sha=$Matches[1].ToUpperInvariant()
        }elseif($line.Trim() -and $line -notmatch '^\s*#' -and $line -notmatch '^\s*(?:dir|header|user-agent|max-connection-per-server|split|continue|check-integrity)='){
            throw 'WIFI_BIND_D4_LINE'
        }
    }
    if(!$started -or !$name -or !$sha -or !$map.TryAdd($name,$sha) -or $map.Count -ne [int]$triad.count){throw 'WIFI_BIND_D4_COUNT'}
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach($row in @($precut.candidates)){
        if(!$seen.Add([string]$row.name) -or !$map.ContainsKey([string]$row.name) -or
           $map[[string]$row.name] -ine $row.sha1 -or
           $row.pre_download_omit_authorized -isnot [bool] -or $row.pre_download_omit_authorized){
            throw 'WIFI_BIND_PRECUT_SET'
        }
    }
    if($seen.Count -ne $map.Count){throw 'WIFI_BIND_PRECUT_SET'}
    [pscustomobject]@{Build=$ActualBuild;UUID=[string]$resolved.UUP_ID;Architecture='amd64';Edition='professional';Language='en-us';Names=@($map.Keys|Sort-Object);QueueSHA256=$queueHash;TriadSHA256=(Get-FileHash -LiteralPath $triadPath).Hash;PrecutSHA256=(Get-FileHash -LiteralPath $precutPath).Hash;ResolvedSHA256=(Get-FileHash -LiteralPath $resolvedPath).Hash;LauncherSHA256=(Get-FileHash -LiteralPath $launcher).Hash;SafeSkipDownload=0}
}

function Assert-BlueLiteWifiFinalState {
    param([Parameter(Mandatory)]$Plan,
          [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$After)
    $post=Get-BlueLiteCapabilityMap $After
    foreach($name in @($Plan.Targets)){
        if(!$post.ContainsKey($name) -or $post[$name] -cne 'NotPresent'){throw "WIFI_FINAL_TARGET_NOT_REMOVED: $name"}
    }
    foreach($name in @($Plan.ProtectedInstalled)){
        if($name -notmatch '^(?i:Microsoft\.Windows\.(?:Wifi|Ethernet)\.Client\.|Language\.Basic~|Microsoft\.Windows\.Sense\.Client~)'){continue}
        if(!$post.ContainsKey($name) -or $post[$name] -cne 'Installed'){throw "WIFI_FINAL_PROTECTED_LOST: $name"}
    }
    return $true
}
