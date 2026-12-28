#requires -Version 7.5
# Read-only for the BlueLite PS7 x64 Hyper-V host. Use before growth and after each retirement.
# Pass forecast peak incremental bytes. A zero forecast is a measurement only.
# Exit 0 means capacity check passed, 17 means blocked. No classification authorizes deletion.
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateRange(0,9223372036854775807)][long]$ProjectedGrowthBytes)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try {
    if (!$IsWindows -or ![Environment]::Is64BitProcess) { throw 'Use x64 Windows PowerShell 7.5 or later.' }
    $guard = 'C:\work\scripts\R055_OP60_WorkLimit_v1.ps1'
    $temp = 'C:\work\_UUP\temp'
    foreach ($path in @('C:\work','C:\work\scripts','C:\work\_UUP',$temp,$guard)) {
        $item = Get-Item -LiteralPath $path -Force
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Alias at $path" }
    }
    if ((Get-FileHash -LiteralPath $guard).Hash -ne 'D81C07627039C67FBB1D4183B9FF4E6B709C005ACC99A657456A5ECF2138D860') {
        throw 'Work limit guard needs fresh review.'
    }
    $raw = & ([Environment]::ProcessPath) -NoProfile -NonInteractive -File $guard -ProjectedGrowthBytes $ProjectedGrowthBytes
    $code = $LASTEXITCODE
    if (!$raw) { throw 'No work-limit measurement.' }
    $gate = $raw | ConvertFrom-Json
    if ($gate.ExitCode -ne $code -or $gate.Limit -ne 200000000000L -or
        $gate.ProjectedGrowth -ne $ProjectedGrowthBytes -or $gate.Root -ine 'C:\work' -or
        $code -notin 0,17) { throw 'Invalid capacity response.' }
    $mounted = @($gate.ActiveMounts)
    if ($temp -in $mounted -or 'C:\work\_UUP' -in $mounted -or 'C:\work' -in $mounted) { throw 'Mounted workspace.' }
    $attached = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $vmRoots = [Collections.Generic.List[string]]::new()
    $guests = @(Get-VM)
    foreach ($vm in $guests) {
        if ($vm.Path) { $vmRoots.Add($vm.Path.TrimEnd('\') + '\') }
        $media = @($vm | Get-VMHardDiskDrive) + @($vm | Get-VMDvdDrive)
        foreach ($snapshot in @($vm | Get-VMSnapshot)) {
            $media += @(Get-VMHardDiskDrive -VMSnapshot $snapshot) + @(Get-VMDvdDrive -VMSnapshot $snapshot)
        }
        foreach ($m in $media) { if ($m.Path) { $null = $attached.Add($m.Path) } }
    }
    $buckets = [ordered]@{
        GuestStorage = 0L
        AttachedMedia = 0L
        FinalMedia = 0L
        SourceOP14 = 0L
        ReferenceR052 = 0L
        Archives = 0L
        Other = 0L
    }
    $dirs = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $dirs.Push([IO.DirectoryInfo]::new($temp))
    $excluded = [Collections.Generic.List[string]]::new()
    $roots = @{}
    $total = 0L
    $count = 0
    while ($dirs.Count) {
        foreach ($f in $dirs.Pop().EnumerateFileSystemInfos()) {
            $path = $f.FullName
            if (($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $path -in $mounted) {
                $excluded.Add($path)
                continue
            }
            if ($f -is [IO.DirectoryInfo]) { $dirs.Push($f); continue }
            $rel = [IO.Path]::GetRelativePath($temp,$path)
            $root = $rel.Split('\')[0]
            $size = $f.Length
            $count++
            $total += $size
            if (!$roots.ContainsKey($root)) { $roots[$root] = 0L }
            $roots[$root] += $size
            $kind = 'Other'
            if ($f.Extension -in '.vhd','.vhdx','.avhd','.avhdx','.vmrs','.vmgs','.vmcx','.vsv','.vmdk','.vdi') {
                $kind = 'GuestStorage'
            } elseif ($attached.Contains($path)) {
                $kind = 'AttachedMedia'
            } elseif ($rel -match '^R055_OP\d+\\Final[^\\]*\\') {
                $kind = 'FinalMedia'
            } elseif ($rel -match '^R055_OP14_10248_20261209\\.*\\UUPs\\') {
                $kind = 'SourceOP14'
            } elseif ($rel -match '^R052\\.*\\ISOFOLDER\\sources\\boot\.wim$') {
                $kind = 'ReferenceR052'
            } elseif ($f.Extension -in '.zip','.7z','.rar') {
                $kind = 'Archives'
            } else {
                foreach ($vr in $vmRoots) {
                    if ($path.StartsWith($vr,[StringComparison]::OrdinalIgnoreCase)) { $kind = 'GuestStorage'; break }
                }
            }
            $buckets[$kind] += $size
        }
    }
    if (($buckets.Values | Measure-Object -Sum).Sum -ne $total) { throw 'Category sum differs.' }
    $bySize = @($roots.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object {
        [ordered]@{ Folder = $_.Key; Bytes = $_.Value }
    })
    [ordered]@{
        UTC = [datetime]::UtcNow; PID = $PID; WorkBytes = $gate.WorkBytes; FreeC = $gate.FreeC
        Remaining = $gate.Remaining; Forecast = $ProjectedGrowthBytes; ExitCode = $code
        GuardUTC = $gate.UTC; ActiveMounts = $mounted; TempBytes = $total; TempFiles = $count
        GuestCount = $guests.Count; Groups = $buckets; Excluded = $excluded.ToArray()
        Folders = $bySize; Basis = 'File lengths. Other is unclassified. No automatic deletion.'
    } | ConvertTo-Json -Depth 6 -Compress
    exit $code
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 17
}
