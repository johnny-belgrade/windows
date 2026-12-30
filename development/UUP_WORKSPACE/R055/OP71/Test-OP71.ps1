#requires -Version 7.5
# Offline dispatch tests only. No real child, log, media or environment writes.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$FixtureRoot,
 [Parameter(Mandatory)][string]$PackageZip,
 [string]$Unexpected='',
 [switch]$Reverse
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$FixtureRoot=(Get-Item -LiteralPath $FixtureRoot -Force).FullName
function Get-TextDigest($txt) {
 [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($txt)))
}
function Read-Launcher([string]$text,[string]$expected) {
 if ((Get-TextDigest $text) -cne $expected) {throw 'Unknown launcher'}
 $lines=$text -split '\r\n'
 $replaced=0
 $program=foreach ($i in 0..($lines.Count-1)) {
  $line=$lines[$i]
  if ($line -ceq ' $exitCode=$LASTEXITCODE') {break}
  if ($i -eq 9) {'$root=$FixtureRoot'; continue}
  if ($i -eq 13) {'$id="fixed"'; continue}
  if ($i -ge 24 -and $i -le 30) {continue}
  if ($line -match '^\s*\$env:') {continue}
  if ($line -match '^\s*& \$pwsh ') {
   $line=$line.Replace('& $pwsh ','Save-Dispatch ')
   $replaced++
  }
  $line
 }
 if ($replaced -ne 5) {throw 'Unexpected number of child commands'}
 $body=($program -join [char]10)+[char]10+'} catch { $capture.Reason=$_.Exception.Message; $capture.Code=17 }'
 $errors=$null
 $ast=[Management.Automation.Language.Parser]::ParseInput($body,[ref]$null,[ref]$errors)
 if ($errors.Count) {throw "Invalid observation script $errors"}
 $allowed='Set-StrictMode','Join-Path','PlainDirectory','Get-Item','Get-FileHash','Save-Dispatch'
 foreach ($command in $ast.FindAll({param($n) $n -is [Management.Automation.Language.CommandAst]},$true)) {
  if ($command.InvocationOperator -ne 'Unknown' -or $command.GetCommandName() -notin $allowed) {throw "Unexpected command $command"}
 }
 if ($body -match 'CreateDirectory|::Copy\(|\$env:|::Write|Start-Process|Invoke-Expression') {throw 'Unexpected effect'}
 $ast.GetScriptBlock()
}
function Save-Dispatch {
 # Keep argument boundaries, including optional splat parameters and switches.
 $capture.Calls++
 $capture.Arguments=@($args | ForEach-Object { [string]$_ })
 $capture.Code=0
}
function Measure-Route($script,$parameters) {
 $capture=[ordered]@{Calls=0;Code=-1;Reason='';Arguments=@()}
 $timer=[Diagnostics.Stopwatch]::StartNew()
 $null=& $script @parameters
 $timer.Stop()
 $capture.Milliseconds=[Math]::Round($timer.Elapsed.TotalMilliseconds,3)
 [pscustomobject]$capture
}
$stream=[io.file]::OpenRead($PackageZip)
try {
 if ((Get-FileHash -InputStream $stream).Hash -cne 'BA0912079F51AE50D9B3004887D72E42033B3545EAE169651FC69AF3620B81BF') {throw 'Unknown RC6.4'}
 $stream.Position=0
 $zip=[io.compression.ziparchive]::new($stream,[io.compression.ziparchivemode]::Read,$true)
 try {
  $reader=[io.streamreader]::new($zip.GetEntry('Run.ps1').Open())
  try {$original=$reader.ReadToEnd()} finally {$reader.Dispose()}
 } finally {$zip.Dispose()}
} finally {$stream.Dispose()}
$draft=[io.file]::ReadAllText((Join-Path $FixtureRoot 'Run.ps1'))
if ((Get-FileHash -LiteralPath (Join-Path $FixtureRoot 'SHA256SUMS.txt')).Hash -cne 'B471C83018143A9C45EA4F48E6EEC25B03A0C3B0C75FAD1ED44580F5EAA53DAF') {throw 'Wrong fixture manifest'}
$before=Read-Launcher $original '4EC2D71857EF97CC9AB94CC9532157A1008A957537BB997B576DFB1B51B5CDA8'
$after=Read-Launcher $draft '35ECAB561AC4D216D5131AE82845C79E0A1D349BA7E3162169A9C84050F8786B'
$cases=@('Inspect','PlanBuild','PlanBuild+Cache','Build','Build+Cache','PackMedia','CompactMedia','TransportMedia','TransportMedia+ESD','VerifyMedia')
if ($Reverse) {[array]::Reverse($cases)}
foreach ($case in $cases) {
 $name=$case.Split('+')[0]
 $params=@{Mode=$name;MediaRoot='MockMedia';ToolDirectory='MockTools';OutputDirectory='MockOutput'}
 if ($case.EndsWith('+Cache')) {$params.CacheManifest='MockCache';$params.AppsCatalog='MockCatalog'}
 if ($case.EndsWith('+ESD')) {$params.ExistingESD='MockESD'}
 if ($Reverse) {$right=Measure-Route $after $params; $left=Measure-Route $before $params}
 else {$left=Measure-Route $before $params; $right=Measure-Route $after $params}
 $source=$name -in 'Inspect','PlanBuild','Build'
 $stop=$source -and $Unexpected.Length -gt 0
 $child=if ($name -eq 'Inspect') {'BlueLite_OP45_OriginalSourceInspect_v1.ps1'} elseif ($source) {'BlueLite_OP46_BuildController_v1.ps1'} else {'PackMedia.ps1'}
 if ($left.Calls -ne 1 -or $left.Code -ne 0 -or !(($left.Arguments -join '|').Contains($child))) {throw "Control $case $($left.Reason)"}
 $argsBefore=ConvertTo-Json -InputObject $left.Arguments -Compress
 $argsAfter=ConvertTo-Json -InputObject $right.Arguments -Compress
 if ($stop) {
  if ($right.Calls -ne 0 -or $right.Code -ne 17 -or $right.Reason -cne "Unlisted Engine file $Unexpected") {throw "Expected early rejection $case $($right.Reason)"}
 } elseif ($right.Calls -ne 1 -or $right.Code -ne 0 -or $argsBefore -cne $argsAfter) {
  throw "Dispatch mismatch $case $($right.Reason) $argsBefore $argsAfter"
 }
 [pscustomobject]@{Case=$case;Source=$source;Child=$child;Baseline=$left;Draft=$right;Blocked=$stop;Parity=($argsBefore -ceq $argsAfter)}
}
