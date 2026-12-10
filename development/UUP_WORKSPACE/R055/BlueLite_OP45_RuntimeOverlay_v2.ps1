# Source-only transformer for OP44 guarded preview; never executes batch or native writers.
[CmdletBinding()]param([Parameter(Mandatory)][string]$InputPath,[Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=Split-Path $OutputPath -Parent
if($OutputPath -cne [IO.Path]::GetFullPath($OutputPath) -or $root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$' -or $root.Length -gt 96 -or (Test-Path -LiteralPath $OutputPath)){throw 'O45_SCOPE'}
foreach($p in @($InputPath,$root)){
 for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){
  if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'O45_REPARSE'}
 }
}
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
$lf=[string][char]10;$crlf=[string][char]13+$lf
$script:raw=[IO.File]::ReadAllText($InputPath,$enc).Replace($crlf,$lf)
$sourceHash=(Get-FileHash -LiteralPath $InputPath).Hash
function One([string]$old,[string]$new){
 $pat='(?m)^'+[regex]::Escape($old)+'$'
 if([regex]::Matches($script:raw,$pat).Count -ne 1){throw "O45_ANCHOR $old"}
 $script:raw=[regex]::Replace($script:raw,$pat,[Text.RegularExpressions.MatchEvaluator]{param($m)$new})
}
function Span([string]$first,[string]$last,[string[]]$replacement){
 $pat='(?ms)^'+[regex]::Escape($first)+'\n.*?(?=^'+[regex]::Escape($last)+'$)'
 if([regex]::Matches($script:raw,$pat).Count -ne 1){throw "O45_SPAN $first"}
 $new=($replacement -join $lf)+$lf
 $script:raw=[regex]::Replace($script:raw,$pat,[Text.RegularExpressions.MatchEvaluator]{param($m)$new})
}
$rows=$script:raw.Split([char]10)
if($rows[4] -cne 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -or $rows[5] -cne 'exit /b 74' -or @($rows|Where-Object{$_ -match '^call :BL43_Event '}).Count -ne 41){throw 'O45_INPUT_GUARD'}
# A normal source has one metadata ESD, AIO=0, _count=0 (not a menu selection).
One 'if %AIO% equ 0 if %_count% neq 1 exit /b 74' 'if %uups_esd_num% neq 1 exit /b 74'
One 'if %AIO% equ 1 if %uups_esd_num% neq 1 exit /b 74' 'if %AIO% neq 0 exit /b 74'
# No detached elevation/QuickEdit re-entry. Keep the existing administrator read check.
Span 'set _uac=-elevated' ':skipQE' @(
 'rem OP45 owner-local, already elevated synchronous entry only'
 '%_Null% reg.exe query HKU\S-1-5-19 || goto :E_Admin'
 ':Passed'
 'goto :skipQE'
)
# Reject unsupported profile before PREPARE and Setup writes, not after output creation.
One ':ISO' (@(
 ':ISO'
 'if %AutoStart% neq 1 exit /b 74'
 'if %uups_esd_num% neq 1 exit /b 74'
 'if %AIO% neq 0 exit /b 74'
 'if %_count% neq 0 exit /b 74'
 'if %_updexist% neq 1 exit /b 74'
 'if /i not "%xOS%"=="amd64" exit /b 74'
 'if /i not "%arch%"=="x64" exit /b 74'
 'if /i not "%editionid%"=="Professional" exit /b 74'
 'if /i not "%langid%"=="en-us" exit /b 74'
 'if %AddUpdates% neq 1 exit /b 74'
 'if %Cleanup% neq 0 exit /b 74'
 'if %ResetBase% neq 0 exit /b 74'
 'if %NetFx3% neq 0 exit /b 74'
 'if %SkipWinRE% neq 1 exit /b 74'
 'if %LCUwinre% neq 0 exit /b 74'
 'if %ForceDism% neq 0 exit /b 74'
 'if %StartVirtual% neq 0 exit /b 74'
 'if %AddDrivers% neq 0 exit /b 74'
 'if %RefESD% neq 0 exit /b 74'
 'if %SkipApps% neq 0 exit /b 74'
 'if %StubAppsFull% neq 1 exit /b 74'
 'if %CustomList% neq 1 exit /b 74'
 'if %SkipISO% neq 0 exit /b 74'
 'if %wim2esd% neq 0 exit /b 74'
 'if %wim2swm% neq 0 exit /b 74'
 'if %winbuild% lss 20348 exit /b 74'
 'if not defined BL45_RUN_ID exit /b 74'
 ) -join $lf)
# Alias names from verified Parent receipt; no fixed shared stock hive aliases.
One 'set SOFTWARE=uiSOFTWARE' 'set "SOFTWARE=BL45_%BL45_RUN_ID%_SOFTWARE"'
One 'set COMPONENTS=uiCOMPONENTS' 'set "COMPONENTS=BL45_%BL45_RUN_ID%_COMPONENTS"'
# Source-only safety guards for offline registry ownership; no automatic host mutation/rollback.
$fail='if !errorlevel! neq 0 (set "BL38_FAIL=73"&exit /b 73)'
$sticky='if defined BL38_FAIL exit /b !BL38_FAIL!'
$guard=@(
 'if /i not "%mumtarget%"=="%_mount%" (set "BL38_FAIL=74"&exit /b 74)'
 'if not defined BL45_RUN_ID (set "BL38_FAIL=74"&exit /b 74)'
) -join $lf
$lines=$script:raw.Split([char]10)
$out=[Collections.Generic.List[string]]::new()
$load=0;$unload=0;$component=0;$edges=0;$pXmlEdges=0;$commitAliasChecks=0
foreach($line in $lines){
 if($line -match '^\s*reg\.exe load HKLM\\%SOFTWARE% '){
  $out.Add($guard)
  $out.Add('reg.exe query HKLM\%SOFTWARE% %_Null% && (set "BL38_FAIL=74"&exit /b 74)')
  $out.Add($line);$out.Add($fail);$load++;continue
 }
 if($line -match '^reg\.exe query HKLM\\%COMPONENTS% %_Null% \|\| reg\.exe load '){
  $out.Add($guard);$out.Add($line);$out.Add($fail);$component++;continue
 }
 if($line -match '^\s*reg\.exe unload HKLM\\%SOFTWARE% '){
  $out.Add($guard);$out.Add($line);$out.Add($fail);$unload++;continue
 }
 if($line -match '^reg\.exe unload HKLM\\%COMPONENTS% '){
  $out.Add($guard)
  # Stock EndChk sometimes never loaded COMPONENTS; only unload this run's alias if present.
  $out.Add('reg.exe query HKLM\%COMPONENTS% %_Null% && (')
  $out.Add($line);$out.Add($fail);$out.Add(')')
  $unload++;continue
 }
 if($line -match '^call :BL43_Event (?:PreCommit|PreRelease) '){
  $out.Add('reg.exe query HKLM\%SOFTWARE% %_Null% && (set "BL38_FAIL=74"&exit /b 74)')
  $out.Add('reg.exe query HKLM\%COMPONENTS% %_Null% && (set "BL38_FAIL=74"&exit /b 74)')
  $out.Add($line);$commitAliasChecks++;continue
 }
 if($line -match '^if (?:not defined safeos if not defined overall|not defined lcumsu if %_build% lss 26052|defined callclean if %_clnwinpe% equ 0) call :cleanup$'){
  $out.Add($line);$out.Add($sticky);$edges++;continue
 }
 if($line -match '^\s*(?:if defined basekbn )?call :(?:hiveON|hiveOFF|regBase|sbsconfig|cleanup)(?:\s|$)'){
  $out.Add($line);$out.Add($sticky);$edges++;continue
 }
 if($line -match '^if %_build% neq 18362 \(call :Winner\) else \(call :Suppress\)$'){
  $out.Add($line);$out.Add($sticky);$edges++;continue
 }
 if($line -match '^for %%# in \(%(?:fupdt|supdt|cupdt|dupdt)%\) do .*&call :pXML\)$'){
  # Guard inside loop body, before another iteration can execute.
  $out.Add($line.Substring(0,$line.Length-1))
  $out.Add($sticky);$out.Add(')');$pXmlEdges++;continue
 }
 if($line -match '^if %_build% .*call :Latent '){
  $out.Add($line);$out.Add($sticky);$edges++;continue
 }
 if($line -ceq 'call :appx_wim'){
  $out.Add($line);$out.Add($sticky);$edges++;continue
 }
 $out.Add($line)
}
if($load -ne 3 -or $component -ne 3 -or $unload -ne 4 -or $pXmlEdges -ne 4 -or $commitAliasChecks -ne 12 -or $edges -lt 24){throw "O45_HIVE_TOPOLOGY $load/$component/$unload/$pXmlEdges/$edges"}
$script:raw=$out -join $lf
# For modern profile refuse the stock manual CBS manifest repair branches until reviewed.
# They are not part of the proven ordinary DISM lifecycle.
foreach($label in @(':Latent',':Suppress',':Winner',':svcpkg')){
 One $label ($label+$lf+'rem OP45 unproved manual CBS repair branch is a HOLD'+$lf+'set "BL38_FAIL=74"'+$lf+'exit /b 74')
}
# Do not permit a nonzero AppX/hive state to reach the next observer.
$rows=$script:raw.Split([char]10)
if($rows[4] -cne 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -or $rows[5] -cne 'exit /b 74' -or @($rows|Where-Object{$_ -match '^call :BL43_Event '}).Count -ne 41 -or $script:raw -match '(?im)^set (SOFTWARE=uiSOFTWARE|COMPONENTS=uiCOMPONENTS)$|^.*!d1! !d2! !d3! !d4! & cmd\.exe|^.*start cmd\.exe -Arg.*-verb runas'){throw 'O45_RESIDUAL'}
$b=$enc.GetBytes($script:raw.Replace($lf,$crlf))
$f=[IO.File]::Open($OutputPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='PASS_GUARDED_RUNTIME_SOURCE_ONLY';InputSHA=$sourceHash;OutputSHA=(Get-FileHash -LiteralPath $OutputPath).Hash;Output=$OutputPath;HiveLoads=$load;ComponentLoads=$component;HiveUnloads=$unload;CallGuards=$edges;LoopGuards=$pXmlEdges;CommitReleaseAliasChecks=$commitAliasChecks;RunAllowed=$false;Native='NOT_RUN'}
