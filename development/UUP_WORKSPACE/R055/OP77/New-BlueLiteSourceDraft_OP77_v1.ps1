#requires -Version 7.5
# Development only. Constructs a fresh tree without running its contents.
# Supply a separate OP76 Build-capture identity. Never derive it from the Plan file.
[CmdletBinding()]param(
    [Parameter(Mandatory)][string]$BaseZip,
    [Parameter(Mandatory)][string]$EvidenceZip,
    [Parameter(Mandatory)][string]$Destination
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$utf=[Text.UTF8Encoding]::new($false,$true)
$lf=[string][char]10
$ctlName='Engine/BlueLite_OP46_BuildController_v1.ps1'
$inspectName='Engine/BlueLite_OP45_OriginalSourceInspect_v1.ps1'
$innerName='Engine/BlueLite_Package_SHA256.txt'
$outerName='SHA256SUMS.txt'
function PinnedArchive([string]$File,[string]$Expected) {
    $stream=[IO.File]::OpenRead($File)
    try {
        if ((Get-FileHash -InputStream $stream -Algorithm SHA256).Hash -cne $Expected) {throw 'OP77_INPUT_DIGEST'}
        $stream.Position=0
        return [IO.Compression.ZipArchive]::new($stream,'Read',$false)
    } catch { $stream.Dispose(); throw }
}
function MemberBytes($Entry) {
    $buf=[byte[]]::new([int]$Entry.Length)
    $src=$Entry.Open()
    try { $src.ReadExactly($buf,0,$buf.Length) } finally { $src.Dispose() }
    return ,$buf
}
function Hex([byte[]]$Data) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Data))
}
function Lines([byte[]]$Data) {
    $utf.GetString($Data).TrimStart([char]0xFEFF) -split '\r?\n'
}
function Manifest([string]$File,[string]$Prefix,[int]$Count) {
    $seen=@{}
    $rows=foreach ($line in (Lines $files[$File])) {
        if ($line -eq '') {continue}
        if ($line -cnotmatch '^([A-F0-9]{64}) \*(.+)$') { throw 'OP77_BAD_ROW' }
        $name=$Matches[2]
        $key=$Prefix+$name
        $seen.Add($key,$true)
        if (!$files.ContainsKey($key)) { throw 'OP77_MEMBER_MISSING' }
        $hash=Hex $files[$key]
        if ($key -notin $changed -and $hash -cne $Matches[1]) { throw 'OP77_UNEXPECTED_CHANGE' }
        $hash+' *'+$name
    }
    if ($seen.Count -ne $Count) { throw 'OP77_MANIFEST_COUNT' }
    return ,$utf.GetBytes(($rows -join $lf)+$lf)
}
if (!$IsWindows -or ![Environment]::Is64BitProcess) { throw 'PS7 x64 Windows required' }
$dest=[IO.Path]::GetFullPath($Destination)
if (Test-Path -LiteralPath $dest) { throw 'Choose an unused draft directory' }
for ($node=[IO.Directory]::GetParent($dest); $node; $node=$node.Parent) {
    if (!$node.Exists -or ($node.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'OP77_PARENT' }
}
$files=@{}
$a=PinnedArchive $BaseZip 'F41734F002490B32A3D03C42F1F8278EFBB6C8A350C9713E7E8C72CC2AEAE91F'
try {
    foreach ($e in $a.Entries) {
        if ($e.FullName -cnotmatch '^[A-Za-z0-9_.+-]+(?:/[A-Za-z0-9_.+-]+)*$' -or $e.FullName.Contains('..')) {throw 'OP77_PATH'}
        $files.Add($e.FullName,(MemberBytes $e))
    }
} finally { $a.Dispose() }
$b=PinnedArchive $EvidenceZip '51144F8DD325CE8831F54D562F1F502596B63346E38083E738A8EFFF98608835'
try { $files[$inspectName]=MemberBytes $b.GetEntry('Methods/PatchedInspector.ps1') } finally { $b.Dispose() }
if ($files.Count -ne 82 -or
    (Hex $files[$inspectName]) -cne 'B2479FADEC27C139EB3F1EAD003381A3B7E28CA2623BC30FFEC19A6D8FF43327' -or
    (Hex $files['Run.ps1']) -cne '35ECAB561AC4D216D5131AE82845C79E0A1D349BA7E3162169A9C84050F8786B' -or
    (Hex $files[$ctlName]) -cne 'B2D680F09D1308D030F0C27D6F2C085071BE3E33CC5C828F47CBFB23AC34B09E') { throw 'OP77_BASE' }

# One-based line numbers are valid only for the pinned inputs above.
$run=@('')+@(Lines $files['Run.ps1'])
$ctl=@('')+@(Lines $files[$ctlName])
if ($run[79] -notlike '*OriginalSourceInspect*' -or $ctl[52] -notlike '*-Mode Inspect*') {throw 'OP77_LAYOUT'}
$extra=@(
    ' [string]$WindowsQueueFile='''','
    ' [string]$RetainedD4Identity='''''
)
$forward=@(
    ' $d4=@{}'
    ' if ($PSBoundParameters.ContainsKey(''WindowsQueueFile'')) {'
    '  if ([string]::IsNullOrWhiteSpace($WindowsQueueFile)) {throw ''D4_MISSING_LOCAL''}'
    '  $d4.WindowsQueueFile=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($WindowsQueueFile)'
    ' }'
    ' if ($PSBoundParameters.ContainsKey(''RetainedD4Identity'')) {'
    '  if ($RetainedD4Identity -cnotmatch ''\A[A-Fa-f0-9]{64}\z'') {throw ''D4_REFERENCE_FORMAT''}'
    '  $d4.RetainedD4Identity=$RetainedD4Identity'
    ' }'
)
$draftRun=@(
    $run[1..5]
    ($run[6]+',')
    $extra[0]
    ($extra[1]+',')
    ' [switch]$OfflineOnly'
    $run[7..77]
    ' if ($OfflineOnly -and $Mode -ne ''Inspect'') {throw ''OFFLINE_ONLY_REQUIRES_INSPECT''}'
    $forward
    ' if ($d4.Count -and $Mode -notin ''Inspect'',''PlanBuild'',''Build'') {throw ''D4_REQUIRES_SOURCE_MODE''}'
    $run[78]
    '  $inspectFlags=@()'
    '  if ($OfflineOnly) { $inspectFlags+=''-OfflineOnly'' }'
    ($run[79]+' @d4 @inspectFlags')
    $run[80..91]
    '  foreach ($key in $d4.Keys) { $options.Add($key,$d4[$key]) }'
    $run[92..($run.Count-1)]
)
$draftCtl=@(
    $ctl[1..9]
    ($ctl[10]+',')
    $extra
    $ctl[11..51]
    $forward
    ($ctl[52].Replace(' -PackageRoot $root *>',' -PackageRoot $root @d4 *>'))
    $ctl[53..($ctl.Count-1)]
)
$files['Run.ps1']=$utf.GetBytes($draftRun -join $lf)
$files[$ctlName]=$utf.GetBytes($draftCtl -join $lf)
foreach ($name in 'Run.ps1',$ctlName,$inspectName) {
    $errors=$null
    [void][Management.Automation.Language.Parser]::ParseInput($utf.GetString($files[$name]),[ref]$null,[ref]$errors)
    if ($errors.Count) {throw ($errors.Message -join ', ')}
}
$changed=@('Run.ps1',$ctlName,$inspectName,$innerName)
$files[$innerName]=Manifest $innerName 'Engine/' 73
$files[$outerName]=Manifest $outerName '' 81
[void][IO.Directory]::CreateDirectory($dest)
foreach ($name in $files.Keys) {
    $path=Join-Path $dest $name
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    $out=[IO.File]::Open($path,'CreateNew','Write','None')
    try { $out.Write($files[$name]); $out.Flush($true) } finally { $out.Dispose() }
}
[pscustomobject]@{
    Root=$dest
    Members=$files.Count
    Run=Hex $files['Run.ps1']
    Controller=Hex $files[$ctlName]
    Inspector=Hex $files[$inspectName]
    Inner=Hex $files[$innerName]
    Outer=Hex $files[$outerName]
}
