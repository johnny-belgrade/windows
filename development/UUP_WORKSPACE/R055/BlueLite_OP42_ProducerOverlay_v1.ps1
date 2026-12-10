# Source-only overlay, deliberately retains OP41 unconditional HOLD guard.
[CmdletBinding()]param([Parameter(Mandatory)][string]$InputPath,[Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root='C:\work\_UUP\temp\R055_OP42\Draft'
if([IO.Path]::GetFullPath($OutputPath) -cne $OutputPath -or (Split-Path $OutputPath -Parent) -cne $root -or (Test-Path -LiteralPath $OutputPath)){throw 'O42_OUTPUT'}
if((Get-FileHash -LiteralPath $InputPath).Hash -cne 'D7631CDFB227E1720719C1817FC488FA3CD0234C202554ABDAB3BBA937787FA2'){throw 'O42_INPUT'}
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252);$nl=[string][char]10;$crlf=[string][char]13+[string][char]10
$script:src=$enc.GetString([IO.File]::ReadAllBytes($InputPath)).Replace($crlf,$nl)
function ReplaceExact([string]$old,[string]$new,[int]$count=1){
 $p=[regex]::Escape($old)
 if([regex]::Matches($script:src,$p).Count -ne $count){throw "O42_ANCHOR $old"}
 $script:src=$script:src.Replace($old,$new)
}
$sort=@(
 'call :BL42_Sorted'
 'if defined BL38_FAIL exit /b !BL38_FAIL!'
 'call :uups_ref'
 'if defined BL38_FAIL exit /b !BL38_FAIL!'
) -join $nl
ReplaceExact ('call :uups_ref'+$nl+'if defined BL38_FAIL exit /b !BL38_FAIL!') $sort 2
$sub=@(
 ':BL42_Sorted'
 'if not defined BL38_PARENT_SHA (set "BL38_FAIL=70"&exit /b 70)'
 'if not defined BL38_ARCHIVE (set "BL38_FAIL=70"&exit /b 70)'
 'if not defined BLUELITE_OP46_SOURCE_VENDOR_SHA256 (set "BL38_FAIL=70"&exit /b 70)'
 '"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "!_work!\BlueLite\BlueLite_OP38_SourceGate_v1.ps1" -Mode Sorted -Root "!_work!" -Archive "%BL38_ARCHIVE%" -ArchiveSHA "%BLUELITE_OP46_SOURCE_VENDOR_SHA256%" -ParentSHA "%BL38_PARENT_SHA%"'
 'if errorlevel 1 (set "BL38_FAIL=70"&exit /b 70)'
 'set "BL38_SORTED_SHA="'
 'set /p BL38_SORTED_SHA=<"!_work!\BlueLite_Logs\OP38.Sorted.sha256"'
 'if not defined BL38_SORTED_SHA (set "BL38_FAIL=70"&exit /b 70)'
 'exit /b 0'
 ''
 ':BL38_Pre'
 'rem OP42 native lifecycle integration not complete; prevent legacy gate execution'
 'set "BL38_FAIL=74"'
 'exit /b 74'
 ''
 ':BL38_Post'
 'set "BL38_FAIL=74"'
 'exit /b 74'
 ''
) -join $nl
$p='(?ms)^:BL38_Pre\n.*?(?=^:appx_wim$)'
if([regex]::Matches($script:src,$p).Count -ne 1){throw 'O42_OLD_GATE'}
$script:src=[regex]::Replace($script:src,$p,[Text.RegularExpressions.MatchEvaluator]{param($m)$sub+$nl})
$before=@(
 'if /i not "%_file%"=="ISOFOLDER\sources\install.wim" exit /b 74'
 'if %_count% neq 1 exit /b 74'
 'if %AIO% equ 1 if %uups_esd_num% neq 1 exit /b 74'
 '"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "!_work!\BlueLite\BlueLite_OP42_InstallProducer_v1.ps1" -Phase Before -Root "!_work!" -MetadataESD "!MetadataESD!" -ParentSHA "!BL38_PARENT_SHA!" -SortedSHA "!BL38_SORTED_SHA!"'
 'if errorlevel 1 exit /b 74'
 'set "BL42_EXPORT_PRE_SHA="'
 'set /p BL42_EXPORT_PRE_SHA=<"!_work!\BlueLite_Logs\OP42.ExportBefore.sha256"'
 'if not defined BL42_EXPORT_PRE_SHA exit /b 74'
 'wimlib-imagex.exe export "!MetadataESD!" 3 %_file% --ref="!_UUP!\*.esd" %_rrr% %_Supp%'
) -join $nl
ReplaceExact 'wimlib-imagex.exe export "!MetadataESD!" 3 %_file% --ref="!_UUP!\*.esd" %_rrr% %_Supp%' $before
# Check the three mutually exclusive first-index metadata changes, inside existing block.
$pat='(?m)^(wimlib-imagex\.exe info %_file% 1 .*%_Nul3%)$'
if([regex]::Matches($script:src,$pat).Count -ne 3){throw 'O42_INFO_COUNT'}
$script:src=[regex]::Replace($script:src,$pat,[Text.RegularExpressions.MatchEvaluator]{param($m)$m.Value+$nl+'if errorlevel 1 exit /b 74'})
$after=@(
 '"%BLUELITE_OP29_PS7%" -NoProfile -NonInteractive -File "!_work!\BlueLite\BlueLite_OP42_InstallProducer_v1.ps1" -Phase After -Root "!_work!" -MetadataESD "!MetadataESD!" -ParentSHA "!BL38_PARENT_SHA!" -SortedSHA "!BL38_SORTED_SHA!" -BeforeSHA "!BL42_EXPORT_PRE_SHA!"'
 'if errorlevel 1 exit /b 74'
 'set _img=1'
) -join $nl
ReplaceExact ('set _img=1'+$nl+'if %_count% gtr 1') ($after+$nl+'if %_count% gtr 1')
if(!$script:src.Contains('rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE'+$nl+'exit /b 74')){throw 'O42_GUARD'}
$b=$enc.GetBytes($script:src.Replace($nl,$crlf))
$f=[IO.File]::Open($OutputPath,[IO.FileMode]::CreateNew)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='PASS_GUARDED_PRODUCER_SOURCE';Output=$OutputPath;SHA=(Get-FileHash -LiteralPath $OutputPath).Hash;Bytes=$b.Length;RunAllowed=$false}
