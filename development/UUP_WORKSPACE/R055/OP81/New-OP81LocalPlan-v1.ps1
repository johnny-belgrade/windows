#requires -Version 7.5
# Development only. Read the pinned OP80 archive and write two new files.
# Never run any archive member. Never modify an extracted tree in place.
[CmdletBinding()]param(
    [Parameter(Mandatory)][string]$InputZip,
    [Parameter(Mandatory)][string]$Destination
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (!$IsWindows -or ![Environment]::Is64BitProcess) {throw 'Windows PS7 x64 required'}
$src=[IO.Path]::GetFullPath($InputZip)
$out=[IO.Path]::GetFullPath($Destination)
foreach ($path in $src,$out) {
    for ($parent=[IO.Directory]::GetParent($path); $parent; $parent=$parent.Parent) {
        if (!$parent.Exists -or ($parent.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw 'Invalid parent'}
    }
}
if ((Get-Item -LiteralPath $src -Force).LinkType -or (Test-Path -LiteralPath $out)) {throw 'Require regular source and unused destination'}
$sha='49D35D6863E20C3F72D4CDA3B7B3AA49011AADD6251A786645517D7082F836CC'
$before='D9C7519308DA139F93422BA96934D00229A6A866D75AB4B108E30FFED769D99D'
$utf=[Text.UTF8Encoding]::new($false,$true)
function Get-Hex([byte[]]$Data) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Data))
}
function Write-New([string]$Name,[byte[]]$Data) {
    $handle=[IO.File]::Open((Join-Path $out $Name),'CreateNew','Write','None')
    try {$handle.Write($Data); $handle.Flush($true)} finally {$handle.Dispose()}
}
$stream=[IO.File]::OpenRead($src)
try {
    if ((Get-FileHash -InputStream $stream).Hash -cne $sha) {throw 'OP80 SHA mismatch'}
    $stream.Position=0
    $arc=[IO.Compression.ZipArchive]::new($stream,'Read',$true)
    try {
        $raw=@{}
        foreach ($name in 'PRE_MAX.cmd','SHA256SUMS.txt') {
            $entry=$arc.GetEntry($name)
            $buffer=[byte[]]::new($entry.Length)
            $r=$entry.Open()
            try {$r.ReadExactly($buffer,0,$buffer.Length)} finally {$r.Dispose()}
            $raw.Add($name,$buffer)
        }
    } finally {$arc.Dispose()}
} finally {$stream.Dispose()}
if ((Get-Hex $raw['PRE_MAX.cmd']) -cne $before) {throw 'Wrong root CMD'}
$cmd=$utf.GetString($raw['PRE_MAX.cmd'])
$manifest=$utf.GetString($raw['SHA256SUMS.txt'])
$start='if /i "%~1"=="--plan-build" goto plan'
$entry='if /i "%~1"=="--plan-local" goto planlocal'
$local=@(
    ':planlocal'
    'if "%~2"=="" goto usage'
    'if "%~3"=="" goto usage'
    'if not "%~6"=="" goto usage'
    'if not "%~7"=="" goto usage'
    'if not "%~8"=="" goto usage'
    'if not "%~9"=="" goto usage'
    'if "%~4"=="" if not "%~5"=="" goto usage'
    'if not exist "%~2" goto usage'
    '>> "%BOOT%" echo Route=PlanLocal'
    '"%PS7%" -NoLogo -NoProfile -NonInteractive -File "%~dp0Run.ps1" -Mode PlanBuild -WindowsQueueFile "%~2" -RetainedD4Identity "%~3" -CacheManifest "%~4" -AppsCatalog "%~5"'
    'set "rc=%ERRORLEVEL%"'
    '>> "%BOOT%" echo ChildExit=%rc%'
    'exit /b %rc%'
)
$crlf=[string][char]13+[char]10
if (!$cmd.Contains($start+$crlf) -or !$cmd.Contains($crlf+':usage'+$crlf) -or
    $cmd.Contains('--plan-local') -or !$manifest.Contains($before+' *PRE_MAX.cmd')) {throw 'OP80 layout'}
$cmd=$cmd.Replace($start,$entry+$crlf+$start)
$cmd=$cmd.Replace($crlf+':usage'+$crlf,$crlf+($local -join $crlf)+$crlf+':usage'+$crlf)
$cmd=$cmd.Replace('echo [HOLD] Use --verify-media','echo [HOLD] Use --plan-local QUEUE REFERENCE_SHA256 [CACHE [APPS]], --verify-media')
$cmdBytes=$utf.GetBytes($cmd)
$after=Get-Hex $cmdBytes
$newManifest=$manifest.Replace($before+' *PRE_MAX.cmd',$after+' *PRE_MAX.cmd')
if ($newManifest -ceq $manifest -or $cmd -notmatch '(?m)^:planlocal\r?$') {throw 'Patch failed'}
[void](New-Item -ItemType Directory -Path $out)
Write-New 'PRE_MAX.cmd' $cmdBytes
Write-New 'SHA256SUMS.txt' ($utf.GetBytes($newManifest))
[pscustomobject]@{
    Source=$sha
    Previous=$before
    CMD=$after
    Manifest=Get-Hex ($utf.GetBytes($newManifest))
}
