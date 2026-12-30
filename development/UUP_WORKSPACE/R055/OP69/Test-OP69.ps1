#requires -Version 7.5
# R055 OP69, Windows, PS7. Inspect a standalone RC6.4 package tree only.
# -Observe returns rejected cases for diagnostics. Default behavior throws on rejection.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$TreePath,
    [Parameter(Mandatory)][string]$SourceZip,
    [Parameter(Mandatory)][ValidateSet('Original','OP68')][string]$Profile,
    [switch]$Observe
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if (!$IsWindows -or ![environment]::Is64BitProcess) { throw 'Windows x64 required' }
$TreePath=(Get-Item -LiteralPath $TreePath -Force).FullName
$engine=Join-Path $TreePath 'Engine'
$finalName='Engine/BlueLite/FinalWim.ps1'
$innerName='Engine/BlueLite_Package_SHA256.txt'
$outerName='SHA256SUMS.txt'
$sourceSHA='BA0912079F51AE50D9B3004887D72E42033B3545EAE169651FC69AF3620B81BF'
$draftSHA='6EC271BF19E00F4AC2C6F79CFE3C0FED4C4A8CFADB66B4BE77FB3A8F33389261'
function StreamSHA($stream) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream))
}
function TextSHA([string]$value) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($value)))
}
function ReadSource([string]$member) {
    $r=[IO.StreamReader]::new($archive.GetEntry($member).Open())
    try { $r.ReadToEnd() } finally { $r.Dispose() }
}
function WalkTree($dir) {
    foreach ($item in Get-ChildItem -LiteralPath $dir -Force) {
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.LinkType) { throw "Link $item" }
        if ($item.PSIsContainer) { WalkTree $item.FullName }
        else {
            $rel=[IO.Path]::GetRelativePath($TreePath,$item.FullName).Replace('\','/')
            $actual.Add($rel,(Get-FileHash -LiteralPath $item.FullName).Hash)
        }
    }
}
function AuditList($member,$prefix,$limit) {
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($row in [IO.File]::ReadAllLines((Join-Path $TreePath $member))) {
        if ($row -cnotmatch '^([A-F0-9]{64}) \*([A-Za-z0-9_.+/-]+)$') { throw "Invalid row in $member" }
        $name=$prefix+$Matches[2]
        if ($name -ceq $member -or !$known.ContainsKey($name) -or !$seen.Add($name)) { throw "Invalid reference $name" }
        if ($actual[$name] -cne $Matches[1]) { $name }
    }
    if ($seen.Count -ne $limit) { throw "Incomplete manifest $member" }
}
# The executable fragments come only from the pinned source stream. The staged tree is data.
function Probe($root,$member,$numbers,$suffix,$expectedCount) {
    $lines=(ReadSource $member) -split '\r?\n'
    $snippet=(@(foreach ($n in $numbers) { $lines[$n-1] }) -join [char]10)+[char]10+$suffix
    $snippet=$snippet.Replace('$PSScriptRoot','$root')
    $parseErrors=$null
    $ast=[Management.Automation.Language.Parser]::ParseInput($snippet,[ref]$null,[ref]$parseErrors)
    if ($parseErrors.Count) { throw "Invalid excerpt $member" }
    $allowed='Join-Path','PlainDirectory','Get-Item','Get-FileHash','Test-Path','AssertBL','SHA','ValidateManifest','Assert','Hash','Inspect-Package','Check','Digest'
    foreach ($cmd in $ast.FindAll({param($node) $node -is [Management.Automation.Language.CommandAst]},$true)) {
        if ($allowed -notcontains $cmd.GetCommandName()) { throw "Unexpected command $cmd" }
    }
    try { $result=& ($ast.GetScriptBlock()) }
    catch { return $_.Exception.Message }
    if ($result -isnot [int] -or $result -ne $expectedCount) { throw "Unexpected reader count $member" }
    'OK'
}
for ($node=[IO.DirectoryInfo]::new($TreePath); $node; $node=$node.Parent) {
    if (!$node.Exists -or ($node.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Invalid root $node" }
}
$stream=[IO.File]::OpenRead($SourceZip)
try {
    if ((StreamSHA $stream) -cne $sourceSHA) { throw 'Wrong source ZIP' }
    $stream.Position=0
    $archive=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read,$true)
    try {
        $known=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
        $actual=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
        foreach ($entry in $archive.Entries) {
            if (!$entry.Name) { continue }
            $handle=$entry.Open()
            try { $known.Add($entry.FullName,(StreamSHA $handle)) } finally { $handle.Dispose() }
        }
        if ($known.Count -ne 82) { throw 'Source count' }
        if ($Profile -eq 'OP68') {
            $oldSHA=$known[$finalName]
            $innerText=(ReadSource $innerName).Replace($oldSHA,$draftSHA)
            $outerText=(ReadSource $outerName).Replace($oldSHA,$draftSHA).Replace($known[$innerName],(TextSHA $innerText))
            $known[$finalName]=$draftSHA
            $known[$innerName]=TextSHA $innerText
            $known[$outerName]=TextSHA $outerText
        }
        WalkTree $TreePath
        $extra=@($actual.Keys | Where-Object { !$known.ContainsKey($_) })
        $missing=@($known.Keys | Where-Object { !$actual.ContainsKey($_) })
        if ($missing.Count) { throw "Missing members $missing" }
        $changed=@($known.Keys | Where-Object { $actual[$_] -cne $known[$_] })
        $outerBad=@(AuditList $outerName '' 81)
        $innerBad=@(AuditList $innerName 'Engine/' 73)
        $readers=[ordered]@{
            Run=Probe $TreePath 'Run.ps1' ((17..21)+(33..42)) '$seen.Count' 81
            Preflight=Probe $engine 'Engine/BlueLite/BlueLite_Preflight.ps1' (38..52) '$checked' 73
            Factory=Probe $engine 'Engine/BlueLite_PREMAX_Factory_v11_3.ps1' (@(25,29,30)+(77..92)) 'ValidateManifest $root' 73
            Test=Probe $engine 'Engine/BlueLite_PREMAX_Test.ps1' (@(28,29)+(38..56)) '(Inspect-Package $root).member_count' 73
            Inspect=Probe $engine 'Engine/BlueLite_OP45_OriginalSourceInspect_v1.ps1' (@(22,23)+(46..61)) '$overlays.Count' 73
        }
        $ok=@($readers.Values | Where-Object { $_ -ceq 'OK' }).Count
        $accepted=(!$extra.Count -and !$changed.Count -and !$outerBad.Count -and !$innerBad.Count -and $ok -eq 5)
        if (!$accepted -and !$Observe) { throw "OP69 rejected $TreePath" }
        [pscustomobject]@{
            Profile=$Profile
            Accepted=$accepted
            Members=$actual.Count
            Extra=$extra
            Changed=$changed
            InnerBad=$innerBad
            OuterBad=$outerBad
            Readers=$readers
            Passed=$ok
            FinalSHA=$actual[$finalName]
            InnerSHA=$actual[$innerName]
            OuterSHA=$actual[$outerName]
        }
    } finally { $archive.Dispose() }
} finally { $stream.Dispose() }
