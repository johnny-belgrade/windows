#requires -Version 7.5
# Internal BlueLite OP80 reproducibility test. No conversion or servicing.
[CmdletBinding()]param(
    [Parameter(Mandatory)][ValidateSet('A','B')][string]$Mode,
    [Parameter(Mandatory)][string]$Tree,
    [Parameter(Mandatory)][string]$ReferenceZip,
    [Parameter(Mandatory)][string]$OutputZip
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (!$IsWindows -or ![Environment]::Is64BitProcess) {throw 'Windows PS7 x64 only'}
$base=[IO.Path]::GetFullPath($Tree)
$dest=[IO.Path]::GetFullPath($OutputZip)
foreach ($dir in $base,([IO.Path]::GetDirectoryName($dest)),([IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($ReferenceZip)))) {
    for ($i=[IO.DirectoryInfo]::new($dir); $i; $i=$i.Parent) {
        if (!$i.Exists -or ($i.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw 'Invalid parent'}
    }
}
if ((Test-Path -LiteralPath $dest) -or [IO.Path]::GetExtension($dest) -ine '.zip' -or
    $dest.StartsWith($base.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) {throw 'Need fresh ZIP outside input'}
$pin='B4C98FF390F58B940B78FB996884A34786E0E2412FF1970767615C48583A1AE3'
$ref=[IO.File]::OpenRead($ReferenceZip)
try {
    if ((Get-FileHash -InputStream $ref).Hash -cne $pin) {throw 'Reference mismatch'}
    $ref.Position=0
    $archive=[IO.Compression.ZipArchive]::new($ref,'Read',$true)
    try {
        $reader=[IO.StreamReader]::new($archive.GetEntry('Journal/DRAFT.json').Open())
        try {$draft=$reader.ReadToEnd()|ConvertFrom-Json} finally {$reader.Dispose()}
    } finally {$archive.Dispose()}
} finally {$ref.Dispose()}
$rows=@{}
foreach ($row in $draft.Nodes) {
    if ($row.Dir) {continue}
    $key=$row.Name.Replace('\','/')
    if ($key -cnotmatch '^[A-Za-z0-9_.+-]+(?:/[A-Za-z0-9_.+-]+)*$' -or $key.Contains('..')) {throw 'Unsafe name'}
    $rows.Add($key,$row)
}
if ($rows.Count -ne 82) {throw 'Reference count'}
$paths=@{}
foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -Force) {
    if ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) {throw 'Link'}
    if ($f.PSIsContainer) {continue}
    $key=[IO.Path]::GetRelativePath($base,$f.FullName).Replace('\','/')
    if (!$rows.ContainsKey($key) -or $rows[$key].Name.Replace('\','/') -cne $key -or $f.Length -ne $rows[$key].Bytes) {throw 'Input difference'}
    $paths.Add($key,$f.FullName)
}
if ($paths.Count -ne 82) {throw 'Missing input'}
function Read-CheckedBytes([string]$Name) {
    $data=[IO.File]::ReadAllBytes($paths[$Name])
    if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($data)) -cne $rows[$Name].SHA) {throw "Changed $Name"}
    return ,$data
}
[string[]]$keys=$rows.Keys
[Array]::Sort($keys,[StringComparer]::Ordinal)
$clock=[Diagnostics.Stopwatch]::StartNew()
$cache=@{}
if ($Mode -eq 'B') {
    for ($i=$keys.Length-1; $i -ge 0; $i--) {
        $cache.Add($keys[$i],(Read-CheckedBytes $keys[$i]))
    }
}
$stamp=[DateTimeOffset]::new(2027,1,1,0,0,0,[TimeSpan]::Zero)
$stream=[IO.File]::Open($dest,'CreateNew','Write','None')
try {
    $zip=[IO.Compression.ZipArchive]::new($stream,'Create',$true)
    try {
        foreach ($name in $keys) {
            if ($Mode -eq 'A') {$buf=Read-CheckedBytes $name} else {$buf=$cache[$name]}
            $member=$zip.CreateEntry($name,[IO.Compression.CompressionLevel]::Optimal)
            $member.LastWriteTime=$stamp
            $member.ExternalAttributes=32
            $writer=$member.Open()
            try {$writer.Write($buf,0,$buf.Length)} finally {$writer.Dispose()}
        }
    } finally {$zip.Dispose()}
    $stream.Flush($true)
} finally {$stream.Dispose()}
$clock.Stop()
[pscustomobject]@{
    PID=$PID
    Mode=$Mode
    Path=$dest
    Bytes=(Get-Item -LiteralPath $dest).Length
    SHA=(Get-FileHash -LiteralPath $dest).Hash
    Members=$keys.Length
    PackagingMs=[math]::Round($clock.Elapsed.TotalMilliseconds,3)
    Runtime=[Environment]::Version.ToString()
    PowerShell=$PSVersionTable.PSVersion.ToString()
}
