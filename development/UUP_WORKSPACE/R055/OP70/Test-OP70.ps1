#requires -Version 7.5
# OP70. Windows PS7 x64. Offline test fixture for the three verified source layouts.
# The two read-only excerpts come from the pinned RC6.4 stream, never from a test tree.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Root,
    [Parameter(Mandatory)][string]$PackageZip,
    [Parameter(Mandatory)][string]$VendorZip,
    [switch]$Observe
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (!$IsWindows -or ![Environment]::Is64BitProcess) { throw 'Windows x64 required' }
$Root=(Get-Item -LiteralPath $Root -Force).FullName
$engineDir=Join-Path $Root 'Engine'
$allowedVendors=@{
    '3ACD1E923FDA2573DF923AE27360EBAAF20E91DF86D3AC043EB22184172091A9'='26300.10075'
    'D1DD29C8DF7DE82D6B5C2B94249E72ED32D8A222C77434212D414E1F4C99A46C'='26300.10248'
    '9D616AA6C671C1D691031CBA8FDACF85F598988B197AD409C8577FAF89C69ED8'='26300.10253'
}
function Open-VerifiedZip($path,$pins) {
    $stream=[IO.File]::OpenRead($path)
    try {
        $sha=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream))
        if ($sha -cnotin $pins) { throw "Unrecognized archive $path" }
        $stream.Position=0
        [pscustomobject]@{SHA=$sha;Zip=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read,$false)}
    } catch { $stream.Dispose(); throw }
}
function Confirm-PlainPath([string]$path) {
    for ($item=Get-Item -LiteralPath $path -Force; $item; $item=$parent) {
        if ($item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Linked path $path" }
        $parent=if ($item.PSIsContainer) { $item.Parent } else { $item.Directory }
        if ($parent) { $parent=Get-Item -LiteralPath $parent.FullName -Force }
    }
}
function Get-Reader($member,$numbers,$suffix) {
    $r=[IO.StreamReader]::new($package.Zip.GetEntry($member).Open())
    try { $lines=$r.ReadToEnd() -split '\r?\n' } finally { $r.Dispose() }
    $code=(@(foreach ($number in $numbers) { $lines[$number-1] }) -join [char]10)+[char]10+$suffix
    $code=$code.Replace('$PSScriptRoot','$engineDir')
    $errors=$null
    $ast=[Management.Automation.Language.Parser]::ParseInput($code,[ref]$null,[ref]$errors)
    if ($errors.Count) { throw "Excerpt syntax $errors" }
    $commands='Join-Path','PlainDirectory','Get-Item','Get-FileHash','Check','Digest','Get-ChildItem','ForEach-Object','Where-Object'
    foreach ($cmd in $ast.FindAll({param($n) $n -is [Management.Automation.Language.CommandAst]},$true)) {
        if ($cmd.GetCommandName() -notin $commands) { throw "Unexpected command $cmd" }
    }
    $ast.GetScriptBlock()
}
# Only Engine is a closed set. Use the authenticated root manifest, not a fixed global count.
function Get-BlueLiteEngineDifference([string]$EnginePath,[string[]]$RootMembers) {
    $expected=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $dirs=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($member in $RootMembers) {
        if (!$member.StartsWith('Engine/',[StringComparison]::Ordinal)) { continue }
        $name=$member.Substring(7)
        if (!$expected.Add($name)) { throw "Duplicate $name" }
        while ($name.Contains('/')) {
            $name=$name.Substring(0,$name.LastIndexOf('/'))
            [void]$dirs.Add($name)
        }
    }
    if (!$expected.Count) { throw 'No Engine entries' }
    $stack=[Collections.Generic.Stack[string]]::new()
    $stack.Push($EnginePath)
    while ($stack.Count) {
        $dir=$stack.Pop()
        $node=Get-Item -Force -LiteralPath $dir
        if (!$node.PSIsContainer -or $node.LinkType -or ($node.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Unexpected directory $dir" }
        foreach ($item in Get-ChildItem -LiteralPath $dir -Force) {
            $rel=[IO.Path]::GetRelativePath($EnginePath,$item.FullName).Replace('\','/')
            if ($item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Linked member $rel" }
            if ($item.PSIsContainer) {
                if (!$dirs.Contains($rel)) { "ExtraDir Engine/$rel" }
                $stack.Push($item.FullName)
            } elseif (!$expected.Remove($rel)) { "Extra Engine/$rel" }
        }
    }
    foreach ($missing in $expected) { "Missing Engine/$missing" }
}
Confirm-PlainPath $Root
Confirm-PlainPath $engineDir
Confirm-PlainPath (Join-Path $Root 'SHA256SUMS.txt')
if ((Get-FileHash -LiteralPath (Join-Path $Root 'SHA256SUMS.txt')).Hash -cne 'C89E556F0AA53ABDA427DA032272340379FB771790D7C3F74ECCEE9506BF0BB1') { throw 'Wrong candidate manifest' }
$package=Open-VerifiedZip $PackageZip @('BA0912079F51AE50D9B3004887D72E42033B3545EAE169651FC69AF3620B81BF')
try {
    $source=Open-VerifiedZip $VendorZip @($allowedVendors.Keys)
    try {
        $archiveName=[IO.Path]::GetFileName($VendorZip)
        $selected=Join-Path $Root $archiveName
        Confirm-PlainPath $selected
        if ((Get-FileHash -LiteralPath $selected).Hash -cne $source.SHA) { throw 'Local vendor ZIP mismatch' }
        $runReader=Get-Reader 'Run.ps1' ((17..21)+(23..24)+(33..42)) '$seen'
        $engine=$engineDir
        $work=Join-Path $Root 'BlueLite_Work'
        $logs=Join-Path $Root 'BlueLite_Logs'
        $members=@(& $runReader)
        if ($members.Count -ne 81) { throw 'Root manifest count' }
        $diff=@(Get-BlueLiteEngineDifference -EnginePath $engineDir -RootMembers $members)
        if ($diff.Count -and !$Observe) { throw ('Engine inventory rejected: '+($diff -join ', ')) }
        $inspectReader=Get-Reader 'Engine/BlueLite_OP45_OriginalSourceInspect_v1.ps1' (@(22,23,42,43)+(46..116)) '[pscustomobject]@{Archive=$run.OriginalArchiveSHA256;Build=$build;UUID=$uuid;Overlay=$overlays.ToArray();Docs=$hasDocs}'
        $run=@{}
        $OriginalArchive=''
        $OriginalSourcesDir=''
        $inspection=& $inspectReader
        if ($inspection.Build -cne $allowedVendors[$source.SHA] -or $inspection.Archive -cne $source.SHA -or $inspection.Docs) { throw 'Source association' }
        $inner=@($inspection.Overlay | ForEach-Object { 'Engine/'+$_.Replace('\','/') })
        $listed=@($members | Where-Object { $_.StartsWith('Engine/') -and $_ -cne 'Engine/BlueLite_Package_SHA256.txt' })
        if ($inner.Count -ne 73 -or (Compare-Object $inner $listed -CaseSensitive)) { throw 'Root and Engine disagree' }
        $verified=0
        foreach ($entry in $source.Zip.Entries) {
            $file=Join-Path $Root $entry.FullName
            Confirm-PlainPath $file
            $stream=$entry.Open()
            try { $hash=(Get-FileHash -InputStream $stream).Hash } finally { $stream.Dispose() }
            if ((Get-FileHash -LiteralPath $file).Hash -cne $hash) { throw "Vendor member mismatch $($entry.FullName)" }
            $verified++
        }
        if ($verified -ne 11) { throw 'Fixture vendor count' }
        [pscustomobject]@{
            Build=$inspection.Build
            UUID=$inspection.UUID
            Archive=$source.SHA
            RootRows=$members.Count
            EngineRows=$inner.Count
            VendorMembers=$verified
            Selected=$inner
            Difference=$diff
            Accepted=($diff.Count -eq 0)
        }
    } finally { $source.Zip.Dispose() }
} finally { $package.Zip.Dispose() }
