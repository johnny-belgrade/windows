# Guarded source transformer only. Does not invoke the converter or service an image.
[CmdletBinding()]param([Parameter(Mandatory)][string]$InputPath,[Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=Split-Path $OutputPath -Parent
if($OutputPath -cne [IO.Path]::GetFullPath($OutputPath) -or $root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$' -or $root.Length -gt 96 -or (Test-Path -LiteralPath $OutputPath)){throw 'OP46_SCOPE'}
foreach($p in @($InputPath,$root)){
 for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){
  if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'OP46_REPARSE'}
 }
}
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
$lf=[string][char]10;$crlf=[string][char]13+$lf
$raw=[IO.File]::ReadAllText($InputPath,$enc).Replace($crlf,$lf)
$lines=$raw.Split([char]10)
if($lines[4] -cne 'rem OP41_SOURCE_DRAFT_DO_NOT_EXECUTE' -or $lines[5] -cne 'exit /b 74'){throw 'OP46_GUARD'}
$inputSHA=(Get-FileHash -LiteralPath $InputPath).Hash
$out=[Collections.Generic.List[string]]::new()
$lcu=0;$sv=0;$px=0;$replace=0;$insideLCU=$false
$hold='if defined BL38_FAIL exit /b !BL38_FAIL!'
for($i=0;$i -lt $lines.Length;$i++){
 $line=$lines[$i]
 if($line -ceq ':updtlcu'){$insideLCU=$true}
 if($line -ceq ':svcpkg'){
  if($lines[$i+1] -cne 'rem OP45 unproved manual CBS repair branch is a HOLD' -or $lines[$i+2] -cne 'set "BL38_FAIL=74"' -or $lines[$i+3] -cne 'exit /b 74'){throw 'OP46_SVCPKG_ANCHOR'}
  $insideLCU=$false
  $out.Add($line)
  foreach($l in @(
   'rem OP46 compare only; differing MUM requires separate dependency review'
   'if /i not "%mumtarget%"=="%_mount%" (set "BL38_FAIL=74"&exit /b 74)'
   'if not "%~1"=="%~nx1" (set "BL38_FAIL=74"&exit /b 74)'
   'if /i not "%~x1"==".mum" (set "BL38_FAIL=74"&exit /b 74)'
   'if not exist "!_cabdir!\LCUmum\%~1" (set "BL38_FAIL=74"&exit /b 74)'
   'if not exist "%mumtarget%\Windows\Servicing\Packages\%~1" (set "BL38_FAIL=74"&exit /b 74)'
   '"%SystemRoot%\System32\fc.exe" /b "!_cabdir!\LCUmum\%~1" "%mumtarget%\Windows\Servicing\Packages\%~1" >nul 2>&1'
   'if !errorlevel! neq 0 (set "BL38_FAIL=74"&exit /b 74)'
   'echo [OP46] MUM byte-identical; no repair required: %~1'
   'exit /b 0'
  )){$out.Add($l)}
  $i+=3;$replace++;continue
 }
 if($insideLCU -and $line -ceq 'call set _e_=!errorlevel!'){
  $out.Add('set "_e_=!errorlevel!"')
  $out.Add('if !_e_! neq 0 (echo [OP46] LCU returned !_e_!; preserve evidence&set "BL38_FAIL=73"&exit /b 73)')
  $lcu++;continue
 }
 if($insideLCU -and $line -ceq 'call :svcpkg "%%#"'){
  $out.Add($line);$out.Add($hold);$sv++;continue
 }
 if($line -ceq ':pXML'){
  $out.Add($line)
  $out.Add('rem OP46 do not stage a package before the unsupported manual CBS branch')
  $out.Add('set "BL38_FAIL=74"')
  $out.Add('exit /b 74')
  $px++;continue
 }
 $out.Add($line)
}
if($lcu -ne 2 -or $sv -ne 2 -or $px -ne 1 -or $replace -ne 1){throw "OP46_TOPOLOGY $lcu/$sv/$px/$replace"}
$final=$out -join $lf
if($out[4] -cne $lines[4] -or $out[5] -cne $lines[5] -or @($out|Where-Object{$_ -match '^call :BL43_Event '}).Count -ne 41){throw 'OP46_FINAL_GUARD'}
$b=$enc.GetBytes($final.Replace($lf,$crlf))
$f=[IO.File]::Open($OutputPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]@{Status='PASS_GUARDED_CBS_SOURCE_ONLY';InputSHA=$inputSHA;OutputSHA=(Get-FileHash -LiteralPath $OutputPath).Hash;Output=$OutputPath;LCUImmediateExitChecks=$lcu;SvcpkgStickyChecks=$sv;PXmlEntryHold=$px;MumComparisonOnly=$replace;RunAllowed=$false;Native='NOT_RUN'}
