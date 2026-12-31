#requires -Version 7.5
<#
Construct a new source-only inspector from the exact OP72 inspector.
Never modifies the input ZIP or an existing script. The caller must update
the two scratch manifests before testing. No release or Build action here.

-RetainedD4Identity on the generated inspector is the separately trusted
output of Get-BlueLiteD4Identity_OP76_v1.ps1. Do not compute it from the
queue under test. It authenticates no URLs, package bytes or cache contents.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$PackageZip,
    [Parameter(Mandatory)][string]$Destination
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$member = 'Engine/BlueLite_OP45_OriginalSourceInspect_v1.ps1'
$baseHash = '532A6FFC145178C6A39AD7C33743FE61748E80A47844FBAF1411AF076EA602B1'
$utf = [Text.UTF8Encoding]::new($false,$true)
$arc = [IO.Compression.ZipFile]::OpenRead($PackageZip)
try {
    $entries = @($arc.Entries | Where-Object FullName -eq $member)
    if ($entries.Count -ne 1 -or $entries[0].Length -gt 65536) { throw 'OP76_BASE_MEMBER' }
    $data = [byte[]]::new([int]$entries[0].Length)
    $stream = $entries[0].Open()
    try { $stream.ReadExactly($data,0,$data.Length) } finally { $stream.Dispose() }
} finally { $arc.Dispose() }
if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($data)) -cne $baseHash) {
    throw 'OP76_BASE_CHANGED'
}
# Indices below are one-based and valid only for the byte-pinned source.
$line = @('') + @($utf.GetString($data).TrimStart([char]0xFEFF) -split '\r?\n')
if ($line[281] -cne '}' -or $line[189] -notlike '*ORIGINAL_WINDOWS_QUEUE_UUID_OR_COUNT*') {
    throw 'OP76_BASE_LAYOUT'
}
$functions = @'
# OP76 v1. A transport change is not a metadata change. Reject unknown
# directives instead of comparing a subset of the effective queue.
function Get-BLRetainedIdentity([string]$Text,[string]$BuildId,[string]$SourceId,[string]$ZipHash) {
    $index = [Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
    $state = 0
    foreach ($record in ($Text -split '\r?\n')) {
        if ([string]::IsNullOrWhiteSpace($record)) { continue }
        switch ($state) {
            0 {
                if ($record -cnotmatch '^https?://\S+(?:[ \t]+https?://\S+)*[ \t]*$') { throw 'D4_RECORD_URL' }
                $state = 1
            }
            1 {
                if ($record -cnotmatch '^[ \t]*out=([A-Za-z0-9_~.+() -]+)$') { throw 'D4_RECORD_NAME' }
                $key = $Matches[1].ToUpperInvariant()
                if (!(SafeName $key) -or $key -cne $key.Trim() -or $key -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)') {
                    throw 'D4_UNSAFE_NAME'
                }
                if ($index.ContainsKey($key)) { throw 'D4_DUPLICATE_NAME' }
                $state = 2
            }
            2 {
                if ($record -cnotmatch '^[ \t]*checksum=sha-1=([a-fA-F0-9]{40})[ \t]*$') { throw 'D4_RECORD_CHECKSUM' }
                $index.Add($key,$Matches[1].ToUpperInvariant())
                $state = 0
            }
        }
    }
    if ($state -ne 0 -or $index.Count -lt 10) { throw 'D4_INCOMPLETE_QUEUE' }
    $unique = @($index.Keys | Where-Object { $_.EndsWith('.AGGREGATEDMETADATA.CAB') })
    if ($unique.Count -ne 1 -or $unique[0] -cne ($SourceId+'.AggregatedMetadata.cab').ToUpperInvariant()) {
        throw 'D4_SOURCE_UUID'
    }
    $names = [string[]]@($index.Keys)
    [Array]::Sort($names,[StringComparer]::Ordinal)
    $fields = @('BlueLite.RetainedD4.v1',$BuildId,$SourceId.ToLowerInvariant(),$ZipHash.ToUpperInvariant(),[string]$index.Count)
    $fields += @(foreach ($n in $names) { $n + '=' + $index[$n] })
    $value = [Text.Encoding]::UTF8.GetBytes(($fields -join [char]10))
    [pscustomobject]@{ Count=$index.Count; Identity=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($value)) }
}
$queueLock = $null
$vendorLock = $null
$run.RetainedD4Schema = 'BlueLite.RetainedD4.v1'
$run.RetainedD4Status = 'NOT_APPLICABLE'
$run.PayloadBytesVerified = $false
'@
$selection = @'
 # Explicit input wins over the adjacent file. Never downgrade an invalid
 # retained selection into an online fetch. Keep the file open through the
 # native readers so no writer can replace its contents during staging.
 $raw = ''
 $adjacent = Join-Path $Root 'BlueLite_WindowsQueue.original.aria2'
 $explicit = $PSBoundParameters.ContainsKey('WindowsQueueFile')
 if ($explicit -or (Test-Path -LiteralPath $adjacent -ErrorAction Stop)) {
    $run.RetainedD4Status = 'MISMATCH'
    if ($explicit) {
        $run.OriginalQueueOrigin = 'EXPLICIT_SOURCE_FROZEN_QUEUE'
        Check (![string]::IsNullOrWhiteSpace($WindowsQueueFile)) 'D4_MISSING_LOCAL'
        $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($WindowsQueueFile)
    } else {
        $path = $adjacent
        $run.OriginalQueueOrigin = 'USER_ORIGINAL_QUEUE_ADJACENT'
    }
    $run.OriginalQueuePath = $path
    Check ([IO.File]::Exists($path)) 'D4_MISSING_LOCAL'
    for ($node=[IO.FileInfo]::new($path); $null -ne $node; ) {
        Check (($node.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) 'D4_LINK'
        if ($node -is [IO.FileInfo]) { $node=$node.Directory } else { $node=$node.Parent }
    }
    $queueLock = [IO.File]::Open($path,'Open','Read','Read')
    Check ($queueLock.Length -gt 0 -and $queueLock.Length -le 2097152) 'D4_LOCAL_LENGTH'
    $buffer = [byte[]]::new([int]$queueLock.Length)
    $queueLock.ReadExactly($buffer,0,$buffer.Length)
    $raw = [Text.UTF8Encoding]::new($false,$true).GetString($buffer).TrimStart([char]0xFEFF)
    $run.WindowsQueueSHA256 = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($buffer))
    $control = Get-BLRetainedIdentity $raw $build $uuid $run.OriginalArchiveSHA256
    $run.RetainedD4Rows = $control.Count
    if ([string]::IsNullOrWhiteSpace($RetainedD4Identity)) {
        $run.RetainedD4Status = 'UNVERIFIED'
        throw 'D4_INDEPENDENT_REFERENCE_REQUIRED'
    }
    Check ($RetainedD4Identity -cmatch '\A[A-Fa-f0-9]{64}\z') 'D4_REFERENCE_FORMAT'
    Check ($control.Identity -ceq $RetainedD4Identity.ToUpperInvariant()) 'D4_IDENTITY_MISMATCH'
    $run.RetainedD4Identity = $control.Identity
 } else {
    if ($PSBoundParameters.ContainsKey('RetainedD4Identity')) {
        $run.RetainedD4Status = 'MISMATCH'
        throw 'D4_REFERENCE_WITHOUT_LOCAL_QUEUE'
    }
'@
$verified = @'
 if ($null -ne $queueLock) {
    Check ($q.Count -eq $control.Count) 'D4_PARSER_COUNT'
    Check ((Digest $run.OriginalQueuePath) -ceq $run.WindowsQueueSHA256) 'D4_CHANGED_DURING_CHECK'
    $run.RetainedD4Status = 'VERIFIED'
 }
'@
$close = @'
finally {
    if ($null -ne $queueLock) { $queueLock.Dispose() }
    if ($null -ne $vendorLock) { $vendorLock.Dispose() }
}
'@
$parts = @(
    $line[1..8]
    ($line[9] + ',')
    ' [string]$RetainedD4Identity='''''
    $line[10..40]
    $functions
    $line[41..71]
    ' $vendorLock = [IO.File]::Open($vendor,''Open'',''Read'',''Read'')'
    $line[72..157]
    $selection
    $line[171..193]
    $verified
    $line[194..281]
    $close
)
$program = (($parts -join [char]10) -replace '\r\n',([string][char]10)) + [char]10
$errors = $null
[void][Management.Automation.Language.Parser]::ParseInput($program,[ref]$null,[ref]$errors)
if ($errors.Count) { throw ('OP76_GENERATED_SYNTAX '+($errors.Message -join ', ')) }
$bytes = $utf.GetBytes($program)
$dst = [IO.File]::Open($Destination,'CreateNew','Write','None')
try { $dst.Write($bytes); $dst.Flush($true) } finally { $dst.Dispose() }
[pscustomobject]@{ File=$Destination; SHA256=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)) }
