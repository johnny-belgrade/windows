[CmdletBinding()]param([Parameter(Mandatory)][string]$ConverterPath)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
try{
 [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
 $enc=[Text.Encoding]::GetEncoding(1252)
 $p=[IO.Path]::GetFullPath($ConverterPath)
 $root=Split-Path $p -Parent
 if($root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$' -or $root.Length -gt 96){throw 'PATCH_ROOT'}
 $raw=$enc.GetString([IO.File]::ReadAllBytes($p))
 if($raw.Contains('BL38_EXECUTABLE_GATE') -or !$raw.Contains('BLUELITE_MAX_PRE_V2_WIM_HOOK')){throw 'PATCH_WRONG_BASE'}
 $nl=if($raw.Contains("`r`n")){"`r`n"}else{"`n"}
 $raw=$raw.Replace("`r`n","`n")
 function Replace-Exact([string]$pattern,[string]$replacement,[int]$count){
  $m=[regex]::Matches($script:raw,$pattern)
  if($m.Count -ne $count){throw "PATCH_ANCHOR_COUNT $count/$($m.Count) $pattern"}
  $script:raw=[regex]::Replace($script:raw,$pattern,[Text.RegularExpressions.MatchEvaluator]{param($x)$replacement.Replace('{ORIGINAL}',$x.Value)})
 }
 Replace-Exact '(?m)^set "_cabdir=%_drv%\\W10UIuup"$' 'set "_cabdir=%_work%\S"' 1
 Replace-Exact '(?m)^if %_UNC% EQU 1 set "_cabdir=%~dp0temp\\W10UIuup"$' 'if %_UNC% EQU 1 exit /b 73' 1
 Replace-Exact '(?m)^set "_mount=%_drv%\\MountUUP"$' 'set "_mount=%_work%\M"' 1
 Replace-Exact '(?m)^set "_mount=%SystemDrive%\\MountUUP"$' 'set "_mount=%_work%\M"' 1
 # Do not enable the legacy vendor host mitigation workaround.
 Replace-Exact '(?m)^call :DismHostON$' 'rem BL38: legacy host mitigation workaround not invoked' 1
 Replace-Exact '(?m)^call :DismHostOFF$' 'rem BL38: no host mitigation workaround was invoked' 1
 Replace-Exact '(?m)^%_dism1% /Cleanup-Wim %_Null%$' 'rem BL38: no global Cleanup-Wim' 1
 $failure='if defined BL38_FAIL exit /b !BL38_FAIL!'
 Replace-Exact '(?m)^call :appx_wim$' ("{ORIGINAL}"+"`n"+'call :BL38_Post'+"`n"+$failure) 2
 Replace-Exact '(?m)^:dowork$' ("{ORIGINAL}"+"`n"+'if %WimRE% equ 0 call :BL38_Pre'+"`n"+$failure) 1
 Replace-Exact '(?m)^.*call :(?:uups_update|updt_mount|dowork)(?: |\)|$).*$' ("{ORIGINAL}"+"`n"+$failure) 12
 Replace-Exact '(?m)^:finISO$' ("{ORIGINAL}"+"`n"+$failure+"`n"+'if not defined BL38_EARLY_OK exit /b 74') 1
 Replace-Exact '(?m)^%_dism2%:"!_cabdir!" /Mount-Wim /Wimfile:"%_www%" /Index:%_inx% /MountDir:"%_mount%"\nif !errorlevel! neq 0 \(\ncall :dismount 1\ngoto :eof\n\)$' ('%_dism2%:"!_cabdir!" /Mount-Wim /Wimfile:"%_www%" /Index:%_inx% /MountDir:"%_mount%"'+"`n"+'if !errorlevel! neq 0 (set "BL38_FAIL=73"&exit /b 73)') 1
 $sub=@'
:BL38_Pre
rem BL38_EXECUTABLE_GATE
if not defined BL38_PARENT_SHA (set "BL38_FAIL=70"&exit /b 70)
if not defined BL38_ARCHIVE (set "BL38_FAIL=70"&exit /b 70)
if not defined BLUELITE_OP46_SOURCE_VENDOR_SHA256 (set "BL38_FAIL=70"&exit /b 70)
"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "!_work!\BlueLite\BlueLite_OP38_SourceGate_v1.ps1" -Mode Sorted -Root "!_work!" -Archive "%BL38_ARCHIVE%" -ArchiveSHA "%BLUELITE_OP46_SOURCE_VENDOR_SHA256%" -ParentSHA "%BL38_PARENT_SHA%"
if errorlevel 1 (set "BL38_FAIL=70"&exit /b 70)
set "BL38_SORTED_SHA="
set /p BL38_SORTED_SHA=<"!_work!\BlueLite_Logs\OP38.Sorted.sha256"
if not defined BL38_SORTED_SHA (set "BL38_FAIL=70"&exit /b 70)
set "BL38_ATTEMPT=!RANDOM!_!RANDOM!"
powershell.exe -NoProfile -NonInteractive -File "!_work!\BlueLite\BlueLite_OP38_NativeGate_v1.ps1" -Mode Pre -Root "!_work!" -Image "%_www%" -Index %_inx% -Target "%_mount%" -ParentSHA "%BL38_PARENT_SHA%" -SortedSHA "!BL38_SORTED_SHA!" -Attempt "!BL38_ATTEMPT!"
if errorlevel 1 (set "BL38_FAIL=!errorlevel!"&exit /b !errorlevel!)
set "BL38_PRE_SHA="
set /p BL38_PRE_SHA=<"!_work!\BlueLite_Logs\OP38.Pre.!BL38_ATTEMPT!.sha256"
if not defined BL38_PRE_SHA (set "BL38_FAIL=73"&exit /b 73)
exit /b 0

:BL38_Post
if not defined BL38_PRE_SHA (set "BL38_FAIL=73"&exit /b 73)
powershell.exe -NoProfile -NonInteractive -File "!_work!\BlueLite\BlueLite_OP38_NativeGate_v1.ps1" -Mode Post -Root "!_work!" -Image "%_www%" -Index %_inx% -Target "%_mount%" -ParentSHA "%BL38_PARENT_SHA%" -SortedSHA "!BL38_SORTED_SHA!" -Attempt "!BL38_ATTEMPT!"
if errorlevel 1 (set "BL38_FAIL=!errorlevel!"&exit /b !errorlevel!)
set "BL38_EARLY_OK=1"
exit /b 0

'@
 Replace-Exact '(?m)^:appx_wim$' ($sub.Replace("`r`n","`n")+"`n"+'{ORIGINAL}') 1
 $out=$enc.GetBytes($raw.Replace("`n",$nl))
 [IO.File]::WriteAllBytes($p,$out)
 Write-Output ('OP38_PATCH_PASS SHA256='+(Get-FileHash -LiteralPath $p).Hash)
 exit 0
}catch{[Console]::Error.WriteLine($_.Exception.Message);exit 70}
