# Fixture-only identity/freshness decision model. No servicing authority.
Set-StrictMode -Version Latest
function Convert-BL35FixturePath([string]$Path){
    if($Path -notmatch '^[A-Za-z]:\\[A-Za-z0-9_.\\-]+$' -or $Path -match '(?:^|\\)\.{1,2}(?:\\|$)'){throw 'OWN_PATH_SYNTAX'}
    $full=[IO.Path]::GetFullPath($Path).TrimEnd([char]92)
    if($full -ine $Path.TrimEnd([char]92)){throw 'OWN_PATH_NONCANONICAL'}
    $full
}
function Test-BL35FixtureOwnershipContract {
    param([object]$Expected,[object[]]$Observed,[datetimeoffset]$FixtureNow)
    if($Expected.FixtureOnly -ne $true -or $Expected.RunId -notmatch '^[A-Za-z0-9_-]{8,64}$' -or $Expected.Nonce -cnotmatch '^[A-F0-9]{32}$' -or $Expected.SourceSHA -cnotmatch '^[A-F0-9]{64}$'){throw 'OWN_FIXTURE_CONTRACT'}
    $root=Convert-BL35FixturePath $Expected.Root
    if(!$root.StartsWith('C:\work\',[StringComparison]::OrdinalIgnoreCase) -or $root.Length -gt 96){throw 'OWN_ROOT_SCOPE'}
    $m=Convert-BL35FixturePath $Expected.MountPath
    $w=Convert-BL35FixturePath $Expected.ImagePath
    if($m -ine (Join-Path $root 'M') -or $w -ine (Join-Path $root 'ISOFOLDER\sources\install.wim') -or $Expected.Index -ne 1){throw 'OWN_TARGET_CONTRACT'}
    if($Observed.Count -ne 1){throw 'OWN_OBSERVATION_COUNT'}
    $o=$Observed[0]
    if($o.FixtureOnly -ne $true){throw 'OWN_NOT_FIXTURE'}
    if($o.RunId -cne $Expected.RunId -or $o.Nonce -cne $Expected.Nonce -or $o.SourceSHA -cne $Expected.SourceSHA){throw 'OWN_RUN_BINDING'}
    if((Convert-BL35FixturePath $o.Root) -ine $root -or (Convert-BL35FixturePath $o.MountPath) -ine $m -or (Convert-BL35FixturePath $o.ImagePath) -ine $w -or $o.Index -ne $Expected.Index){throw 'OWN_TARGET_MISMATCH'}
    if($o.Status -cne 'OK' -or $o.ReadWrite -ne $true){throw 'OWN_STATE'}
    $start=[datetimeoffset]::ParseExact($Expected.StartedUtc,'o',[Globalization.CultureInfo]::InvariantCulture)
    $seen=[datetimeoffset]::ParseExact($o.ObservedUtc,'o',[Globalization.CultureInfo]::InvariantCulture)
    if($start.Offset.TotalSeconds -ne 0 -or $seen.Offset.TotalSeconds -ne 0 -or $FixtureNow.Offset.TotalSeconds -ne 0 -or $seen -lt $start -or $seen -gt $FixtureNow -or ($FixtureNow-$seen).TotalSeconds -gt 30){throw 'OWN_FRESHNESS'}
    [pscustomobject]@{Status='PASS_FIXTURE_CONTRACT_ONLY';RuntimeAuthority=$false;NativeRollback='NOT_RUN';RunId=$Expected.RunId;Index=$Expected.Index}
}
