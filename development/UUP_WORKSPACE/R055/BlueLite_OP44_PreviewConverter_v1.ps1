# Source-only preview, no native converter invocation or image mutation.
[CmdletBinding()]param([Parameter(Mandatory)][string]$PristineConverter,[Parameter(Mandatory)][string]$OutputDirectory)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if($PSVersionTable.PSVersion -lt [version]'7.5'){throw 'P44_PS75'}
$src=[IO.Path]::GetFullPath($PristineConverter)
$root=[IO.Path]::GetFullPath($OutputDirectory)
if($root -cne $OutputDirectory -or $root.Length -gt 96 -or $root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$' -or (Test-Path -LiteralPath $root)){throw 'P44_FRESH_SHORT_ROOT'}
foreach($p in @($src,(Split-Path $root -Parent))){
 for($n=Get-Item -LiteralPath $p -Force;$n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){
  if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'P44_REPARSE'}
 }
}
[Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
$enc=[Text.Encoding]::GetEncoding(1252)
if([IO.File]::ReadAllText($src,$enc) -match 'BLUELITE_MAX_PRE_V2_WIM_HOOK|OP41_SOURCE_DRAFT_DO_NOT_EXECUTE|:BL43_Event'){throw 'P44_NOT_PRISTINE'}
$srcSHA=(Get-FileHash -LiteralPath $src).Hash
[void][IO.Directory]::CreateDirectory($root)
$bl=Join-Path $PSScriptRoot 'Engine\BlueLite'
$copy=Join-Path $root 'convert-UUP.cmd';$cfg=Join-Path $root 'ConvertConfig.ini'
[IO.File]::Copy($src,$copy,$false)
[IO.File]::Copy((Join-Path $bl 'ConvertConfig.ini'),$cfg,$false)
$ps=Join-Path $PSHOME 'pwsh.exe'
& $ps -NoProfile -NonInteractive -File (Join-Path $bl 'BlueLite_PatchConverter.ps1') -ConverterPath $copy -ConfigPath $cfg -LogPath (Join-Path $root 'PatchConverter.log')
if($LASTEXITCODE -ne 0){throw 'P44_STOCK_PATCH'}
$preview=Join-Path $root 'convert-UUP.OP44-preview.cmd'
$v=& (Join-Path $bl 'BlueLite_OP44_ContextPatcher_v1.ps1') -InputPath $copy -OutputPath $preview
if((Get-FileHash -LiteralPath $src).Hash -cne $srcSHA -or (Get-FileHash -LiteralPath ($copy+'.prebluelite-v1.bak')).Hash -cne $srcSHA -or $v.RunAllowed){throw 'P44_SOURCE_CHANGED'}
$receipt=[ordered]@{Schema='BlueLite.OP44.Preview.v1';Status='PASS_GUARDED_SOURCE_PREVIEW';PID=$PID;PristineSHA=$srcSHA;OrdinarySHA=$v.InputSHA;PreviewSHA=$v.OutputSHA;Preview=$preview;Hunks=$v.Hunks;NativeConverter='NOT_RUN';RunAllowed=$false}
$b=[Text.UTF8Encoding]::new($false).GetBytes(($receipt|ConvertTo-Json))
$f=[IO.File]::Open((Join-Path $root 'Preview.json'),[IO.FileMode]::CreateNew)
try{$f.Write($b,0,$b.Length)}finally{$f.Dispose()}
[pscustomobject]$receipt
