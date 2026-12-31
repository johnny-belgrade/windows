#requires -Version 7.5
<#
Create a metadata identity from a separately retained, trusted OP45 capture.
Supply its SHA256 from independent records. Never enroll a queue under test.
This utility neither fetches data nor reads any path specified by the JSON.
Output excludes transport URLs. The result is not proof of payload bytes.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OriginalArchive,
    [Parameter(Mandatory)][string]$NativeReceipt,
    [Parameter(Mandatory)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ReceiptSHA256,
    [Parameter(Mandatory)][string]$ReferenceQueue
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Read-PinnedText([string]$Path, [string]$Expected) {
    if ($Expected -notmatch '\A[0-9A-Fa-f]{64}\z') { throw 'D4_BAD_PIN' }
    $stream = [IO.File]::Open($Path,'Open','Read','Read')
    try {
        if ($stream.Length -gt 2097152 -or $stream.Length -lt 1) { throw 'D4_REFERENCE_LENGTH' }
        $buf = [byte[]]::new([int]$stream.Length)
        $stream.ReadExactly($buf,0,$buf.Length)
        if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($buf)) -ine $Expected) {
            throw 'D4_REFERENCE_PIN_MISMATCH'
        }
        return [Text.UTF8Encoding]::new($false,$true).GetString($buf).TrimStart([char]0xFEFF)
    } finally { $stream.Dispose() }
}

$proof = Read-PinnedText $NativeReceipt $ReceiptSHA256 | ConvertFrom-Json -AsHashtable -DateKind String
if ($proof.Status -cne 'SOURCE_ONLY_FACTORY_AND_ORIGINAL_D4_PASS' -or
    $proof.OriginalQueueOrigin -cne 'ORIGINAL_VENDOR_GETPHP_HTTP200_ONLY_NO_PAYLOADS' -or
    $proof.FactoryExit -ne 0 -or $proof.SourceD4GateExit -ne 0) {
    throw 'D4_NOT_PRIOR_NATIVE_CAPTURE'
}
$archiveSHA = (Get-FileHash -LiteralPath $OriginalArchive -Algorithm SHA256).Hash
if ($archiveSHA -ine $proof.OriginalArchiveSHA256) { throw 'D4_REFERENCE_VENDOR' }
$build = [string]$proof.Build
if ($build -notmatch '\A\d+\.\d+\z') { throw 'D4_REFERENCE_BUILD' }
$uuid = [guid]::ParseExact([string]$proof.OriginalUUID,'D').ToString('D')
$raw = Read-PinnedText $ReferenceQueue $proof.WindowsQueueSHA256
$map = [Collections.Generic.SortedDictionary[string,string]]::new([StringComparer]::Ordinal)
$state = 0
foreach ($line in ($raw -split '\r?\n')) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    if ($state -eq 0 -and $line -cmatch '^https?://\S+(?:[ \t]+https?://\S+)*[ \t]*$') {
        $state = 1
    } elseif ($state -eq 1 -and $line -cmatch '^[ \t]*out=([A-Za-z0-9_~.+() -]+)$') {
        $key = $Matches[1].ToUpperInvariant()
        if ($key.Contains('..') -or $key.Trim() -cne $key -or $key.EndsWith('.') -or $map.ContainsKey($key)) {
            throw 'D4_BAD_REFERENCE_NAME'
        }
        $state = 2
    } elseif ($state -eq 2 -and $line -cmatch '^[ \t]*checksum=sha-1=([A-Fa-f0-9]{40})[ \t]*$') {
        $map.Add($key,$Matches[1].ToUpperInvariant())
        $state = 0
    } else { throw 'D4_BAD_REFERENCE_RECORD' }
}
if ($state -ne 0 -or $map.Count -lt 10 -or $map.Count -ne $proof.WindowsD4Count -or
    !$map.ContainsKey(($uuid + '.AggregatedMetadata.cab').ToUpperInvariant()) -or
    @($map.Keys | Where-Object { $_.EndsWith('.AGGREGATEDMETADATA.CAB') }).Count -ne 1) {
    throw 'D4_BAD_REFERENCE_SET'
}
# UTF-8 without BOM. LF separators, no final newline. Ordinal ASCII upper-case keys.
$fields = @('BlueLite.RetainedD4.v1', $build, $uuid, $archiveSHA, [string]$map.Count)
$fields += @(foreach ($entry in $map.GetEnumerator()) { $entry.Key + '=' + $entry.Value })
$canonical = [Text.Encoding]::UTF8.GetBytes(($fields -join [char]10))
[pscustomobject]@{
    Schema = 'BlueLite.RetainedD4.v1'
    Build = $build
    UUID = $uuid
    OriginalArchiveSHA256 = $archiveSHA
    Count = $map.Count
    ReceiptSHA256 = $ReceiptSHA256
    QueueSHA256 = $proof.WindowsQueueSHA256
    Identity = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($canonical))
}
