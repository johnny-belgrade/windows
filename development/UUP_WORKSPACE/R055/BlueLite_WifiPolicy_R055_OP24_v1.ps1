# R055 OP24 v1 - source-only policy, no native mutation or import-time side effects.
# Approved exact identities are capability contracts, not build-specific UBR/UUID selectors.
function Get-BlueLiteWifiIdentityMap {
    $families = @(
        'Broadcom.Bcmpciedhd63','Broadcom.Bcmwl63a','Broadcom.Bcmwl63al',
        'Intel.Netwbw02','Intel.Netwew00','Intel.Netwew01','Intel.Netwlv64',
        'Intel.Netwns64','Intel.Netwsw00','Intel.Netwtw02','Intel.Netwtw04',
        'Intel.Netwtw06','Intel.Netwtw08','Intel.Netwtw10',
        'Marvel.Mrvlpcie8897','Qualcomm.Athw8x','Qualcomm.Athwnx',
        'Qualcomm.Qcamain10x64','Ralink.Netr28x','Realtek.Rtl8192se',
        'Realtek.Rtwlane','Realtek.Rtwlane01','Realtek.Rtwlane13'
    )
    $map = @{}
    foreach ($family in $families) {
        $map["Microsoft.Windows.Wifi.Client.$family~~~~0.0.1.0"] =
            ('Microsoft-Windows-Wifi-Client-' + $family.Replace('.','-') + '-FOD-Package-amd64.cab')
    }
    return $map
}

function Get-BlueLiteCapabilityMap {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Capabilities)
    $map = @{}
    foreach ($cap in $Capabilities) {
        $name = [string]$cap.Name
        $state = [string]$cap.State
        if ([string]::IsNullOrWhiteSpace($name) -or $name -cne $name.Trim() -or
            [string]::IsNullOrWhiteSpace($state) -or $map.ContainsKey($name)) {
            throw 'WIFI_POLICY_INVALID_CAPABILITY_INVENTORY'
        }
        $map.Add($name,$state)
    }
    return $map
}

function Get-BlueLiteWifiRemovalPlan {
    param(
        [Parameter(Mandatory)][string]$Build,
        [Parameter(Mandatory)][string]$Architecture,
        [Parameter(Mandatory)][string]$Edition,
        [Parameter(Mandatory)][string]$Language,
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Capabilities,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$VerifiedSourceNames
    )
    if ($Build -notmatch '^26300\.[0-9]+$' -or $Architecture -ine 'amd64' -or
        $Edition -ine 'professional' -or $Language -ine 'en-us') {
        throw 'WIFI_POLICY_SOURCE_PROFILE_MISMATCH'
    }
    $capMap = Get-BlueLiteCapabilityMap $Capabilities
    $approved = Get-BlueLiteWifiIdentityMap
    $source = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($name in $VerifiedSourceNames) {
        if ([string]::IsNullOrWhiteSpace($name) -or $name -cne $name.Trim() -or
            $name -ne [IO.Path]::GetFileName($name) -or $name.Contains('\') -or
            $name.Contains('/') -or -not $source.Add($name)) {
            throw 'WIFI_POLICY_INVALID_SOURCE_SET'
        }
    }
    $rows = foreach ($name in @($capMap.Keys | Sort-Object)) {
        if (-not $name.StartsWith('Microsoft.Windows.Wifi.Client.',[StringComparison]::OrdinalIgnoreCase)) { continue }
        $state = $capMap[$name]
        $cab = if ($approved.ContainsKey($name)) { $approved[$name] } else { $null }
        $decision = if (-not $cab) { 'RETAIN_UNREVIEWED_IDENTITY' }
                    elseif ($state -cne 'Installed') { 'RETAIN_NOT_INSTALLED' }
                    elseif (-not $source.Contains($cab)) { 'RETAIN_SOURCE_NOT_PROVEN' }
                    else { 'REMOVE_AFTER_RECONSTRUCTION_CANDIDATE' }
        [pscustomobject]@{ Name=$name; State=$state; SourceCab=$cab; Decision=$decision }
    }
    [pscustomobject]@{
        Build=$Build
        SourceQueuePolicy='KEEP_ORIGINAL_WINDOWS_QUEUE'
        Rows=@($rows | Where-Object { $null -ne $_ })
        Targets=@($rows | Where-Object { $_.Decision -eq 'REMOVE_AFTER_RECONSTRUCTION_CANDIDATE' } | ForEach-Object { $_.Name })
        ProtectedInstalled=@($capMap.Keys | Where-Object {
            $capMap[$_] -ceq 'Installed' -and $_ -notin @($rows | Where-Object { $_.Decision -eq 'REMOVE_AFTER_RECONSTRUCTION_CANDIDATE' } | ForEach-Object { $_.Name })
        } | Sort-Object)
    }
}

function Assert-BlueLiteWifiRemovalStep {
    param(
        [Parameter(Mandatory)][string]$Target,
        [Parameter(Mandatory)][object[]]$Before,
        [Parameter(Mandatory)][object[]]$After
    )
    $approved = Get-BlueLiteWifiIdentityMap
    $pre = Get-BlueLiteCapabilityMap $Before
    $post = Get-BlueLiteCapabilityMap $After
    if (-not $approved.ContainsKey($Target) -or -not $pre.ContainsKey($Target) -or
        $pre[$Target] -cne 'Installed' -or -not $post.ContainsKey($Target) -or
        $post[$Target] -cne 'NotPresent') { throw 'WIFI_POLICY_EXACT_TARGET_NOT_REMOVED' }
    foreach ($name in $pre.Keys) {
        if ($name -ieq $Target -or $pre[$name] -cne 'Installed') { continue }
        if (-not $post.ContainsKey($name) -or $post[$name] -cne 'Installed') {
            throw "WIFI_POLICY_OTHER_INSTALLED_CAPABILITY_LOST: $name"
        }
    }
    return $true
}
