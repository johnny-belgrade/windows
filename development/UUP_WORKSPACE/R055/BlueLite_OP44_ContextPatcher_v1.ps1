# Guarded source-only preview. Never invokes the converter.
[CmdletBinding()]param([Parameter(Mandatory)][string]$InputPath,[Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$inputFull=[IO.Path]::GetFullPath($InputPath)
$outputFull=[IO.Path]::GetFullPath($OutputPath)
$root=Split-Path $inputFull -Parent
if($inputFull -cne $InputPath -or $outputFull -cne $OutputPath -or (Split-Path $outputFull -Parent) -cne $root -or $root -notmatch '^[A-Za-z]:\\[A-Za-z0-9_.\\-]+$' -or $root.Length -gt 96 -or [IO.Path]::GetExtension($outputFull) -ine '.cmd' -or (Test-Path -LiteralPath $outputFull)){throw 'P44_SCOPE'}
for($n=Get-Item -LiteralPath $inputFull -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'P44_REPARSE'}}
$delta=Join-Path $PSScriptRoot 'BlueLite_OP44_ContextDelta_v1.json'
if((Get-FileHash -LiteralPath $delta).Hash -cne 'EC7F0CE1C795ADB663E9ED33FAB56D9DBB84FA7D3BD630A5F4FF10DC7D3AF262'){throw 'P44_DELTA_PIN'}
$d=Get-Content -LiteralPath $delta -Raw|ConvertFrom-Json
if($d.schema -cne 'BlueLite.OP44.ContextDelta.v1' -or $d.hunks.Count -ne 43){throw 'P44_SCHEMA'}
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
$nl=[string][char]10;$crlf=[string][char]13+$nl
$raw=$enc.GetString([IO.File]::ReadAllBytes($inputFull)).Replace($crlf,$nl)
if($raw.Contains([char]13) -or $raw.Contains('OP41_SOURCE_DRAFT_DO_NOT_EXECUTE') -or $raw.Contains(':BL43_Event')){throw 'P44_INPUT'}
# All anchors must be unique in the original source and in order; never select by line number.
$cursor=0;$parts=[Collections.Generic.List[string]]::new()
foreach($h in $d.hunks){
 $before=($h.before -join $nl)+$nl;$after=($h.after -join $nl)+$nl
 $matches=[regex]::Matches($raw,'(?m)^'+[regex]::Escape($before))
 if($matches.Count -ne 1 -or $matches[0].Index -lt $cursor){throw "P44_CONTEXT_$($h.id)"}
 $at=$matches[0].Index
 $parts.Add($raw.Substring($cursor,$at-$cursor));$parts.Add($after);$cursor=$at+$before.Length
}
$parts.Add($raw.Substring($cursor))
$result=($parts -join '').Replace($nl,$crlf)
$rows=$result.Replace($crlf,$nl).Split([char]10)
if($rows[4] -cne 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -or $rows[5] -cne 'exit /b 74' -or @($rows|Where-Object{$_ -match '^call :BL43_Event '}).Count -ne 41 -or @($rows|Where-Object{$_ -ceq ':BL43_Event'}).Count -ne 1){throw 'P44_GUARD_TOPOLOGY'}
$b=$enc.GetBytes($result)
$f=[IO.File]::Open($outputFull,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='GUARDED_SOURCE_PREVIEW';InputSHA=(Get-FileHash -LiteralPath $inputFull).Hash;OutputSHA=(Get-FileHash -LiteralPath $outputFull).Hash;Hunks=$d.hunks.Count;Output=$outputFull;RunAllowed=$false}
