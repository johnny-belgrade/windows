#requires -Version 7.5
# Internal reproducibility check. No vendor files, QA scripts or metadata from the host enter the ZIP.
[CmdletBinding()]param(
    [Parameter(Mandatory)][ValidateSet('A','B')][string]$Mode,
    [Parameter(Mandatory)][string]$SourceRoot,
    [Parameter(Mandatory)][string]$Scratch
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if (!$IsWindows -or ![Environment]::Is64BitProcess) {throw 'PS7 x64 Windows required'}
$files=@(
    'R055_PREMAX_26300x_OP60_RC6_4/BlueLite_PRE_MAX_26300x_R055_OP60_RC6_4.zip'
    'UUP-history/R055_OP68/OP68-WSearch-QA.zip'
    'UUP-history/R055_OP69/OP69-Manifest-QA.zip'
    'UUP-history/R055_OP71/OP71-Dispatch-QA.zip'
)
$pins=@(
    'BA0912079F51AE50D9B3004887D72E42033B3545EAE169651FC69AF3620B81BF'
    'E36754FC81FEB75D04C776B15558ED180020B2407AF5CB1D9AC9AEAC07F1BE5E'
    '8A459FBC45737D37E8DBC6D87AF91A10615FE7C12835308A0E0A264296FE6B89'
    '26045C33286A1925F8081C90546052C839A86C434E0B3ED3D44BC89970971698'
)
$replace=@{
    'Engine/BlueLite/FinalWim.ps1'=@(1,'FinalWim.ps1')
    'Engine/BlueLite_Package_SHA256.txt'=@(2,'Evidence/Engine/BlueLite_Package_SHA256.txt')
    'Run.ps1'=@(3,'Draft/Run.ps1')
    'SHA256SUMS.txt'=@(3,'Draft/SHA256SUMS.txt')
}
function Check-Parents([string]$path) {
    for ($dir=[IO.DirectoryInfo]::new($path); $dir; $dir=$dir.Parent) {
        if (!$dir.Exists -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw "Invalid directory $dir"}
    }
}
$SourceRoot=[io.path]::GetFullPath($SourceRoot)
$Scratch=[io.path]::GetFullPath($Scratch)
Check-Parents $Scratch
$destination=Join-Path $Scratch ($Mode+'2.zip')
if (Test-Path -LiteralPath $destination) {throw 'Choose a fresh output location'}
$archives=@{}
$stamp=[DateTimeOffset]::new(2026,12,30,0,0,0,[TimeSpan]::Zero)
$timer=[Diagnostics.Stopwatch]::StartNew()
try {
    foreach ($i in 0..3) {
        $path=Join-Path $SourceRoot $files[$i]
        Check-Parents ([io.path]::GetDirectoryName($path))
        $f=Get-Item -LiteralPath $path -Force
        if ($f.LinkType -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw "Invalid source $path"}
        $handle=[IO.File]::OpenRead($path)
        try {
            if ((Get-FileHash -InputStream $handle).Hash -cne $pins[$i]) {throw "Source mismatch $path"}
            $handle.Position=0
            $archives[$i]=[IO.Compression.ZipArchive]::new($handle,[IO.Compression.ZipArchiveMode]::Read,$false)
        } catch { $handle.Dispose();throw }
    }
    $members=@{}
    foreach ($entry in $archives[0].Entries) {
        $name=$entry.FullName
        if ($name -cnotmatch '^[a-zA-Z0-9_+.-]+(?:/[a-zA-Z0-9_+.-]+)*$' -or $name.Contains('..')) {throw "Unsafe name $name"}
        if ($replace.ContainsKey($name)) {
            $spec=$replace[$name]
            $members.Add($name,$archives[$spec[0]].GetEntry($spec[1]))
        } else { $members.Add($name,$entry) }
    }
    if ($members.Count -ne 82 -or ($members.Values|Measure-Object Length -Sum).Sum -ne 679253) {throw 'Wrong input set'}
    [string[]]$names=$members.Keys
    [array]::Sort($names,[StringComparer]::Ordinal)
    $buffers=@{}
    if ($Mode -eq 'B') {
        for ($i=$names.Count-1;$i -ge 0;$i--) {
            $name=$names[$i]
            $src=$members[$name].Open()
            $mem=[io.memorystream]::new()
            try { $src.CopyTo($mem);$buffers.Add($name,$mem.ToArray()) }
            finally { $mem.Dispose();$src.Dispose() }
        }
        foreach ($arc in $archives.Values) { $arc.Dispose() }
        $archives.Clear()
    }
    $sink=[io.file]::Open($destination,'CreateNew','Write','None')
    try {
        $bundle=[IO.Compression.ZipArchive]::new($sink,[IO.Compression.ZipArchiveMode]::Create,$true)
        try {
            foreach ($name in $names) {
                $entry=$bundle.CreateEntry($name,[IO.Compression.CompressionLevel]::Optimal)
                $entry.LastWriteTime=$stamp
                $entry.ExternalAttributes=32
                $dst=$entry.Open()
                try {
                    if ($Mode -eq 'A') {
                        $src=$members[$name].Open()
                        try {
                            # Deflate output can depend on write boundaries. Emit one complete member.
                            $data=[byte[]]::new($members[$name].Length)
                            $src.ReadExactly($data,0,$data.Length)
                            $dst.Write($data,0,$data.Length)
                        } finally { $src.Dispose() }
                    } else {
                        $data=$buffers[$name]
                        $dst.Write($data,0,$data.Length)
                    }
                } finally { $dst.Dispose() }
            }
        } finally { $bundle.Dispose() }
        $sink.Flush($true)
    } finally { $sink.Dispose() }
} finally {foreach ($arc in $archives.Values) { $arc.Dispose() }}
$timer.Stop()
[pscustomobject]@{
    Mode=$Mode
    PID=$PID
    Path=$destination
    Entries=$names.Count
    Bytes=(Get-Item -LiteralPath $destination).Length
    SHA=(Get-FileHash -LiteralPath $destination).Hash
    Milliseconds=[math]::Round($timer.Elapsed.TotalMilliseconds,3)
    PS=$PSVersionTable.PSVersion.ToString()
    Runtime=[Environment]::Version.ToString()
}
