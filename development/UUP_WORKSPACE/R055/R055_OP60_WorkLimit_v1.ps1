#requires -Version 7.5
# BlueLite owner ceiling, 2026-12-26. Read-only. Run before each new large operation.
# Reserve the full peak incremental footprint including temporary copies.
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateRange(0,9223372036854775807)][long]$ProjectedGrowthBytes)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$base='C:\work'
$limit=200000000000L
$code=17
try {
    if (!$IsWindows -or ![Environment]::Is64BitProcess) { throw 'Requires native 64-bit Windows PS7' }
    $fi=[IO.DirectoryInfo]::new($base)
    if (!$fi.Exists -or ($fi.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Invalid work root' }
    $mounts=@(Get-WindowsImage -Mounted -ErrorAction Stop | ForEach-Object { [IO.Path]::TrimEndingDirectorySeparator($_.Path) })
    $dirs=[Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $skipped=[Collections.Generic.List[string]]::new()
    $dirs.Push($fi)
    $bytes=0L
    $files=0L
    while($dirs.Count){
        $dir=$dirs.Pop()
        foreach($item in $dir.EnumerateFileSystemInfos()){
            if($item.FullName -in $mounts -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){
                $skipped.Add($item.FullName)
                continue
            }
            if($item -is [IO.DirectoryInfo]){ $dirs.Push($item) }
            else { $bytes+=$item.Length; $files++ }
        }
    }
    $space=[IO.DriveInfo]::new('C').AvailableFreeSpace
    $remaining=$limit-$bytes
    $ok=($remaining -ge $ProjectedGrowthBytes -and $space -gt $ProjectedGrowthBytes)
    if ($ProjectedGrowthBytes -gt 0 -and $mounts.Count) { $ok=$false }
    if($ok){ $code=0 }
    [ordered]@{
        UTC=[datetime]::UtcNow; PID=$PID; Root=$base; Limit=$limit; WorkBytes=$bytes
        RegularFiles=$files; Remaining=$remaining; FreeC=$space; ProjectedGrowth=$ProjectedGrowthBytes
        ActiveMounts=$mounts; Excluded=$skipped.ToArray(); ExitCode=$code
    } | ConvertTo-Json -Depth 4 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
}
exit $code
