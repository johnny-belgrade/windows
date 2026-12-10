# R055 OP26: fresh native query of the exact owned offline mount after one capability removal.
[CmdletBinding()]param(
    [Parameter(Mandatory)][string]$Mount,
    [Parameter(Mandatory)][string]$BeforePath,
    [Parameter(Mandatory)][string]$NativePath,
    [Parameter(Mandatory)][string]$QAPath
)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BlueLite_WifiPolicy_R055_OP24_v1.ps1')
$before=Get-Content -LiteralPath $BeforePath -Raw|ConvertFrom-Json
$native=Get-Content -LiteralPath $NativePath -Raw|ConvertFrom-Json
if($before.Schema -cne 'BlueLite.Wifi.Before.v1' -or $native.Schema -cne 'BlueLite.Wifi.Native.v1' -or
   [int]$before.PID -eq $PID -or [int]$before.PID -ne [int]$native.PID -or
   $before.Mount -ine [IO.Path]::GetFullPath($Mount) -or $native.Mount -ine $before.Mount -or
   $native.Name -cne $before.Name -or $null -eq $native.ExitCode -or [int]$native.ExitCode -ne 0 -or
   $native.BeforeSHA256 -ine (Get-FileHash -LiteralPath $BeforePath).Hash -or
   $native.StdoutSHA256 -ine (Get-FileHash -LiteralPath $native.StdoutPath).Hash){
    throw 'WIFI_FRESH_QA_NATIVE_RECEIPT_MISMATCH'
}
$after=@(Get-WindowsCapability -Path $Mount -ErrorAction Stop | ForEach-Object {
    [pscustomobject]@{Name=[string]$_.Name;State=[string]$_.State}
})
$null=Assert-BlueLiteWifiRemovalStep $before.Name @($before.Capabilities) $after
$map=Get-BlueLiteCapabilityMap $after
$record=[ordered]@{Schema='BlueLite.Wifi.FreshQA.v1';Status='PASS';PID=$PID;ParentPID=[int]$before.PID;UTC=[DateTime]::UtcNow.ToString('o');Mount=$before.Mount;Name=$before.Name;PhysicalPostState=$map[$before.Name];NativeSHA256=(Get-FileHash -LiteralPath $NativePath).Hash;BeforeSHA256=$native.BeforeSHA256;OtherPreviouslyInstalledRetained=$true;Capabilities=$after}
$bytes=[Text.UTF8Encoding]::new($false).GetBytes(($record|ConvertTo-Json -Depth 8)+[Environment]::NewLine)
$f=[IO.File]::Open($QAPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$f.Write($bytes,0,$bytes.Length)}finally{$f.Dispose()}
Write-Host "WIFI_FRESH_QA_PASS $($record.Name)"
exit 0
