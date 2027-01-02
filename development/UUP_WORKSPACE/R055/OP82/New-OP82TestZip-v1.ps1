#requires -Version 7.5
# Internal OP82 only. No execution or extraction of package code.
[CmdletBinding()]param(
    [Parameter(Mandatory)][string]$BaseZip,
    [Parameter(Mandatory)][string]$ProofZip,
    [Parameter(Mandatory)][ValidateSet('A','B')][string]$Mode,
    [Parameter(Mandatory)][string]$OutputZip
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (!$IsWindows -or ![Environment]::Is64BitProcess) {throw 'Windows PS7 x64 required'}
$basePin='49D35D6863E20C3F72D4CDA3B7B3AA49011AADD6251A786645517D7082F836CC'
$proofPin='AE96C211DC6192ED915D634A6D0A332BE7EA4093B0055F8B7064E66977F93036'
$replace=@{
    'PRE_MAX.cmd'='42E2B3D8DC33342A91D223391D12018D70FCCB2316A54FDC488DFFEA0651D20A'
    'SHA256SUMS.txt'='5B18CA2104B960F36392034F0FABE046771F67CB9604323F60ED316A99F5EA0E'
}
function LocalPath([string]$Path) {
    $full=[IO.Path]::GetFullPath($Path)
    if ($full -notmatch '^[A-Za-z]:\\') {throw 'Use a local drive'}
    for ($d=[IO.Directory]::GetParent($full); $d; $d=$d.Parent) {
        if (!$d.Exists -or ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw 'Invalid parent'}
    }
    $full
}
function Pinned([string]$Path,[string]$Pin) {
    $p=LocalPath $Path
    $i=Get-Item -LiteralPath $p -Force
    if ($i.PSIsContainer -or $i.LinkType -or ($i.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw 'Invalid input'}
    $stream=[IO.File]::OpenRead($p)
    try {
        if ((Get-FileHash -InputStream $stream).Hash -cne $Pin) {throw "Input mismatch $p"}
        $stream.Position=0
        [IO.Compression.ZipArchive]::new($stream,'Read',$false)
    } catch {$stream.Dispose();throw}
}
function Read-Member([string]$Key) {
    $e=$source[$Key]
    $data=[byte[]]::new($e.Length)
    $r=$e.Open()
    try {$r.ReadExactly($data,0,$data.Length)} finally {$r.Dispose()}
    if ($replace.ContainsKey($Key) -and
        [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($data)) -cne $replace[$Key]) {throw "Draft mismatch $Key"}
    return ,$data
}
$dest=LocalPath $OutputZip
if ((Test-Path -LiteralPath $dest) -or [IO.Path]::GetExtension($dest) -ine '.zip') {throw 'Require a new ZIP'}
$source=@{}
$buffers=@{}
$stamp=[DateTimeOffset]::new(2027,1,2,0,0,0,[TimeSpan]::Zero)
$clock=[Diagnostics.Stopwatch]::StartNew()
$base=Pinned $BaseZip $basePin
try {
    $proof=Pinned $ProofZip $proofPin
    try {
        foreach ($entry in $base.Entries) {
            $name=$entry.FullName
            if ($name -cnotmatch '^[A-Za-z0-9_.+-]+(?:/[A-Za-z0-9_.+-]+)*$' -or $name.Contains('..')) {throw 'Unsafe member'}
            if ($replace.ContainsKey($name)) {
                $source.Add($name,$proof.GetEntry('Draft/'+$name))
            } else {$source.Add($name,$entry)}
        }
        if ($source.Count -ne 82) {throw 'Member count'}
        foreach ($key in $replace.Keys) {if (!$source[$key]) {throw "Missing $key"}}
        [string[]]$names=$source.Keys
        [Array]::Sort($names,[StringComparer]::Ordinal)
        if ($Mode -eq 'B') {
            for ($i=$names.Length-1;$i -ge 0;$i--) {
                $buffers.Add($names[$i],(Read-Member $names[$i]))
            }
        }
        $stream=[IO.File]::Open($dest,'CreateNew','Write','None')
        try {
            $archive=[IO.Compression.ZipArchive]::new($stream,'Create',$true)
            try {
                foreach ($name in $names) {
                    if ($Mode -eq 'A') {$buf=Read-Member $name} else {$buf=$buffers[$name]}
                    $e=$archive.CreateEntry($name,[IO.Compression.CompressionLevel]::Optimal)
                    $e.LastWriteTime=$stamp
                    $e.ExternalAttributes=32
                    $writer=$e.Open()
                    try {$writer.Write($buf,0,$buf.Length)} finally {$writer.Dispose()}
                }
            } finally {$archive.Dispose()}
            $stream.Flush($true)
        } finally {$stream.Dispose()}
    } finally {$proof.Dispose()}
} finally {$base.Dispose()}
$clock.Stop()
[pscustomobject]@{
    PID=$PID
    Mode=$Mode
    Path=$dest
    Bytes=(Get-Item -LiteralPath $dest).Length
    SHA=(Get-FileHash -LiteralPath $dest).Hash
    Members=$names.Count
    Ms=[math]::Round($clock.Elapsed.TotalMilliseconds,3)
    PS=$PSVersionTable.PSVersion.ToString()
    Runtime=[Environment]::Version.ToString()
}
