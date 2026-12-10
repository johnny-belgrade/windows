# Source transformer only. Output is intentionally NOT executable until lifecycle integration.
[CmdletBinding()]param([Parameter(Mandatory)][string]$InputPath,[Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$source=[IO.Path]::GetFullPath($InputPath)
$out=[IO.Path]::GetFullPath($OutputPath)
$base='C:\work\_UUP\temp\R055_OP41'
if($out -cne $OutputPath -or !$out.StartsWith($base+'\',[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetExtension($out) -ine '.cmd' -or (Test-Path -LiteralPath $out)){throw 'O41_OUTPUT_SCOPE'}
if((Get-FileHash -LiteralPath $source).Hash -cne 'C90A0B3012F4626B776D198FE8C5E9531E4019325B929AC234D29B37D1D83324'){throw 'O41_INPUT_SHA'}
for($n=Get-Item -LiteralPath (Split-Path $out -Parent) -Force;$n;$n=$n.Parent){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'O41_REPARSE'}}
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
$raw=$enc.GetString([IO.File]::ReadAllBytes($source))
$nl=[string][char]10
$crlf=[string][char]13+[string][char]10
$script:src=$raw.Replace($crlf,$nl)
if($script:src.Contains([char]13)){throw 'O41_LINE_ENDINGS'}
function One([string]$old,[string]$new){
 $pattern='(?m)^'+[regex]::Escape($old)+'$'
 if([regex]::Matches($script:src,$pattern).Count -ne 1){throw "O41_ANCHOR $old"}
 $script:src=[regex]::Replace($script:src,$pattern,[Text.RegularExpressions.MatchEvaluator]{param($m)$new})
}
One '@echo off' ('@echo off'+$nl+'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE'+$nl+'exit /b 74')
One 'set "_dLog=%SystemRoot%\Logs\DISM"' (@(
 'set "BL41_H=%_work%\H"'
 'set "_dLog=%_work%\L"'
 'if exist "%BL41_H%\" exit /b 74'
 'if exist "%_dLog%\" exit /b 74'
 'mkdir "%BL41_H%"'
 'if errorlevel 1 exit /b 74'
 'mkdir "%_dLog%"'
 'if errorlevel 1 exit /b 74'
 'set "BL41_ISO_OK="'
 ) -join $nl)
# Preserve evidence; native system logs are never deleted by this overlay.
One 'del /f /q %_dLog%\* %_Nul3%' 'rem OP41 preserve all run logs'
One 'del /f /q %SystemRoot%\temp\*.mum %_Nul3%' 'rem OP41 fresh H directory, no wildcard MUM deletion'
$pattern='(?i)%SystemRoot%\\temp'
# 37 original tokens, one removed by the exact wildcard replacement.
if([regex]::Matches($script:src,$pattern).Count -ne 36){throw 'O41_TEMP_COUNT'}
$script:src=[regex]::Replace($script:src,$pattern,[Text.RegularExpressions.MatchEvaluator]{param($m)'%BL41_H%'})
# These two existing initialization lines are now redundant; use the already-created run H.
$hinit='if not exist "%BL41_H%\" mkdir "%BL41_H%" %_Nul3%'
$pat='(?m)^'+[regex]::Escape($hinit)+'$'
if([regex]::Matches($script:src,$pat).Count -ne 2){throw 'O41_H_INIT_COUNT'}
$script:src=[regex]::Replace($script:src,$pat,'rem OP41 H was initialized at Begin')
# Scope is ISO with install.wim only. Mark success at the exact native ISO success boundary.
$anchor='if %ERRTEMP% neq 0 goto :E_ISO'+$nl+'set qmsg=Finished.'+$nl+'goto :QUIT'
if([regex]::Matches($script:src,[regex]::Escape($anchor)).Count -ne 1){throw 'O41_ISO_SUCCESS_ANCHOR'}
$script:src=$script:src.Replace($anchor,('if %ERRTEMP% neq 0 goto :E_ISO'+$nl+'set "BL41_ISO_OK=1"'+$nl+'set qmsg=Finished.'+$nl+'goto :QUIT'))
# All original generic quit cleanup is removed in this draft; disposal is a separately proved operation.
$pattern='(?ms)^:QUIT\n.*?(?=^----- Begin wsf script --->)'
if([regex]::Matches($script:src,$pattern).Count -ne 1){throw 'O41_QUIT_COUNT'}
$replacement=@(
 ':QUIT'
 'rem OP41 preserve output, original payload, temporary workspace and evidence'
 'if defined BL38_FAIL exit /b !BL38_FAIL!'
 'if not defined BL41_ISO_OK exit /b 74'
 'exit /b 0'
 ''
 ''
) -join $nl
$script:src=[regex]::Replace($script:src,$pattern,[Text.RegularExpressions.MatchEvaluator]{param($m)$replacement})
# Error exit for pre-Begin failures. Preserve diagnostic text and existing labels.
$pattern='(?ms)^:E_Exit\n.*?(?=^:E_Bin$)'
if([regex]::Matches($script:src,$pattern).Count -ne 1){throw 'O41_E_EXIT_COUNT'}
$script:src=[regex]::Replace($script:src,$pattern,(':E_Exit'+$nl+'exit /b 74'+$nl+$nl))
One 'ren ISOFOLDER %DVDISO%' 'rem OP41 preserve failed ISO workspace'
# Additional stock CAB reference scratch path. Preserve failed inputs and outputs.
$old=@(
 'set _dst=%_drv%\_tmp%_ref%'
 'if exist "%_dst%" (set _dst=%_drv%\_tmp%_rnd%)'
 'mkdir %_dst% %_Nul3%'
 'expand.exe -f:* "!_UUP!\%cbsp%.cab" %_dst%\ %_Null%'
 'wimlib-imagex.exe capture "%_dst%" "temp\%cbsp%.ESD" --compress=%_level% --check --no-acls --norpfix "Edition Package" "Edition Package" %_Null%'
 'rmdir /s /q %_dst%\ %_Nul3%'
 'if exist "%_dst%\" ('
 'mkdir %_drv%\_del %_Null%'
 'robocopy %_drv%\_del %_dst% /MIR /R:1 /W:1 /NFL /NDL /NP /NJH /NJS %_Null%'
 'rmdir /s /q %_drv%\_del\ %_Null%'
 'rmdir /s /q %_dst%\ %_Null%'
 ')'
) -join $nl
$new=@(
 'set "_dst=%BL41_H%\C%_ref%"'
 'if exist "%_dst%" (set "BL38_FAIL=70"&exit /b 70)'
 'mkdir "%_dst%"'
 'if errorlevel 1 (set "BL38_FAIL=70"&exit /b 70)'
 'expand.exe -f:* "!_UUP!\%cbsp%.cab" "%_dst%\" %_Null%'
 'if errorlevel 1 (set "BL38_FAIL=70"&exit /b 70)'
 'wimlib-imagex.exe capture "%_dst%" "temp\%cbsp%.ESD" --compress=%_level% --check --no-acls --norpfix "Edition Package" "Edition Package" %_Null%'
 'if errorlevel 1 (set "BL38_FAIL=70"&exit /b 70)'
 'rem OP41 keep exact CAB extraction for separately verified disposal'
) -join $nl
if([regex]::Matches($script:src,[regex]::Escape($old)).Count -ne 1){throw 'O41_CAB_ANCHOR'}
$script:src=$script:src.Replace($old,$new)
$pattern='(?m)^([ \t]*if exist "temp\\update\.mum" call :uups_cab "%%#")
if($script:src -match '(?i)%SystemRoot%\\temp|%SystemRoot%\\Logs\\DISM|%_drv%\\_del286|robocopy .* /MIR|(?m)^del /f /q %_dLog%\\\*'){throw 'O41_RESIDUAL'}
$b=$enc.GetBytes($script:src.Replace($nl,$crlf))
$f=[IO.File]::Open($out,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='PASS_SOURCE_ISOLATION_OVERLAY_ONLY';InputSHA=(Get-FileHash -LiteralPath $source).Hash;OutputSHA=(Get-FileHash -LiteralPath $out).Hash;Output=$out;Bytes=$b.Length;RunAllowed=$false;NativeConverter='NOT_RUN'}

if([regex]::Matches($script:src,$pattern).Count -ne 1){throw 'O41_CAB_EDGE'}
$script:src=[regex]::Replace($script:src,$pattern,[Text.RegularExpressions.MatchEvaluator]{param($m)$m.Value+$nl+'if defined BL38_FAIL exit /b !BL38_FAIL!'})
$pattern='(?m)^call :uups_ref
if($script:src -match '(?i)%SystemRoot%\\temp|%SystemRoot%\\Logs\\DISM|%_drv%\\_del286|robocopy .* /MIR|(?m)^del /f /q %_dLog%\\\*'){throw 'O41_RESIDUAL'}
$b=$enc.GetBytes($script:src.Replace($nl,$crlf))
$f=[IO.File]::Open($out,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='PASS_SOURCE_ISOLATION_OVERLAY_ONLY';InputSHA=(Get-FileHash -LiteralPath $source).Hash;OutputSHA=(Get-FileHash -LiteralPath $out).Hash;Output=$out;Bytes=$b.Length;RunAllowed=$false;NativeConverter='NOT_RUN'}

if([regex]::Matches($script:src,$pattern).Count -ne 2){throw 'O41_REF_EDGE'}
$script:src=[regex]::Replace($script:src,$pattern,[Text.RegularExpressions.MatchEvaluator]{param($m)$m.Value+$nl+'if defined BL38_FAIL exit /b !BL38_FAIL!'})
if($script:src -match '(?i)%_drv%\\_(?:tmp|del)'){throw 'O41_ROOT_SCRATCH_RESIDUAL'}
# NOTE: the separate indented success branch remains unchanged, and lifecycle/native calls remain HOLD.
if($script:src -match '(?i)%SystemRoot%\\temp|%SystemRoot%\\Logs\\DISM|%_drv%\\_del286|robocopy .* /MIR|(?m)^del /f /q %_dLog%\\\*'){throw 'O41_RESIDUAL'}
$b=$enc.GetBytes($script:src.Replace($nl,$crlf))
$f=[IO.File]::Open($out,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='PASS_SOURCE_ISOLATION_OVERLAY_ONLY';InputSHA=(Get-FileHash -LiteralPath $source).Hash;OutputSHA=(Get-FileHash -LiteralPath $out).Hash;Output=$out;Bytes=$b.Length;RunAllowed=$false;NativeConverter='NOT_RUN'}
