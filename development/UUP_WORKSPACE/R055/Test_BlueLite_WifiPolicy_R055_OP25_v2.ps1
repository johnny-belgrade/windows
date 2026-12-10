# Source-only functional fixtures. No DISM, image, registry, or source queue changes.
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$log=Join-Path $root 'BlueLite_Logs'
$out=Join-Path $log 'RuleFixtures.json'
if(Test-Path -LiteralPath $out){throw 'RECEIPT_EXISTS'}
$policy=Join-Path $root 'BlueLite_WifiPolicy_R055_OP24_v1.ps1'
if((Get-FileHash -LiteralPath $policy).Hash -ne '1AE3EAC5408B87C3058BD5B8DA97940ABFD4598BA1D7CCA1C64D1D721FE21EAB'){throw 'POLICY_HASH'}
if($PSVersionTable.PSEdition -ne 'Core' -or [string](Get-ExecutionPolicy) -ne 'RemoteSigned'){throw 'UNEXPECTED_EXECUTION_LANE'}
$auditPath='C:\work\logs\R055_20261121\OP24_20261210\SourceAudit.json'
$invPath='C:\work\logs\R055_20261121\OP17_20261209\IndependentHoldQA.json'
if((Get-FileHash -LiteralPath $auditPath).Hash -ne '2955582BB1905A1561C7A74DBC692730D8C081A6FA12D0D4D2DE651BE8066417'){throw 'AUDIT_HASH'}
if((Get-FileHash -LiteralPath $invPath).Hash -ne 'B14050DACCD33779C05D44DD500F7F9F9B6B9D87115135BBAD2A96939920C061'){throw 'INVENTORY_HASH'}
$audit=Get-Content -LiteralPath $auditPath -Raw|ConvertFrom-Json
$inv=Get-Content -LiteralPath $invPath -Raw|ConvertFrom-Json
$caps=@($inv.Physical.InstalledCapabilities)
if($caps.Count -ne 29){throw 'BASELINE_COUNT'}
. $policy
$cases=[Collections.Generic.List[object]]::new()
function Assert-Case([string]$Name,[bool]$Condition){
    if(!$Condition){throw "FIXTURE_FAILED: $Name"}
    $cases.Add([pscustomobject]@{Name=$Name;Status='PASS'})
}
function Assert-ExpectedError([string]$Name,[string]$Message,[scriptblock]$Body){
    $caught=$null
    try{& $Body|Out-Null}catch{$caught=$_.Exception.Message}
    Assert-Case $Name ($null -ne $caught -and $caught.StartsWith($Message,[StringComparison]::Ordinal))
}
function New-InventoryWithState([object[]]$Rows,[string]$Target,[string]$State){
    foreach($row in $Rows){[pscustomobject]@{Name=$row.Name;State=if($row.Name -ieq $Target){$State}else{$row.State}}}
}
$sourceRoot='C:\work\_UUP\_UUP_Originals'
$protected=@($caps.Name|Where-Object{$_ -notin $audit.Wifi}|Sort-Object)
foreach($s in $audit.Sources){
    $file=Join-Path $sourceRoot ($s.Build+'_files\Files_List.txt')
    if((Get-FileHash -LiteralPath $file).Hash -ne $s.ListSHA){throw 'SOURCE_LIST_HASH'}
    $names=@(Get-Content -LiteralPath $file|ForEach-Object{($_.Split([char]9))[0]})
    $plan=Get-BlueLiteWifiRemovalPlan $s.Build amd64 professional en-us $caps $names
    Assert-Case ('Source_'+$s.Build) ($plan.Targets.Count -eq 23 -and @(Compare-Object $audit.Wifi $plan.Targets).Count -eq 0 -and @(Compare-Object $protected $plan.ProtectedInstalled).Count -eq 0 -and $plan.SourceQueuePolicy -eq 'KEEP_ORIGINAL_WINDOWS_QUEUE')
}
$source=@($audit.Sources[-1].WifiNamed)
$known=[string]$audit.Wifi[0]
$unknown=[pscustomobject]@{Name='Microsoft.Windows.Wifi.Client.Future.NewAdapter~~~~0.0.1.0';State='Installed'}
$future=Get-BlueLiteWifiRemovalPlan '26300.12345' amd64 professional en-us @($caps+$unknown) $source
Assert-Case 'FutureUnknownRetained' ($future.Targets.Count -eq 23 -and $unknown.Name -in $future.ProtectedInstalled)
$changed=[pscustomobject]@{Name=($known -replace '0\.0\.1\.0$','0.0.2.0');State='Installed'}
$version=Get-BlueLiteWifiRemovalPlan '26300.12345' amd64 professional en-us @($caps+$changed) $source
Assert-Case 'UnknownVersionRetained' ($version.Targets.Count -eq 23 -and $changed.Name -in $version.ProtectedInstalled)
$map=Get-BlueLiteWifiIdentityMap
$missing=Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us $caps @($source|Where-Object{$_ -ne $map[$known]})
Assert-Case 'MissingSourceRetained' ($missing.Targets.Count -eq 22 -and $known -in $missing.ProtectedInstalled)
$non=@(New-InventoryWithState $caps $known 'NotPresent')
$np=Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us $non $source
Assert-Case 'NotPresentNotSelected' ($np.Targets.Count -eq 22)
$empty=Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us @() @()
Assert-Case 'EmptyInventoryNoTargets' ($empty.Targets.Count -eq 0)
$noSource=Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us $caps @()
Assert-Case 'EmptySourceNoTargets' ($noSource.Targets.Count -eq 0 -and $noSource.ProtectedInstalled.Count -eq 29)
$state=@($caps)
foreach($target in $audit.Wifi){
    $after=@(New-InventoryWithState $state $target 'NotPresent')
    Assert-Case ('Step_'+$target) (Assert-BlueLiteWifiRemovalStep $target $state $after)
    $state=$after
}
$remaining=@($state|Where-Object State -ceq Installed|ForEach-Object Name|Sort-Object)
Assert-Case 'FinalProtectedSix' ($remaining.Count -eq 6 -and @(Compare-Object $protected $remaining).Count -eq 0)
Assert-ExpectedError 'FalseSuccess' 'WIFI_POLICY_EXACT_TARGET_NOT_REMOVED' {Assert-BlueLiteWifiRemovalStep $known $caps $caps}
$bad=@($non|Where-Object{$_.Name -ne $audit.Ethernet[0]})
Assert-ExpectedError 'EthernetLost' 'WIFI_POLICY_OTHER_INSTALLED_CAPABILITY_LOST' {Assert-BlueLiteWifiRemovalStep $known $caps $bad}
$bad2=@($non|Where-Object{$_.Name -ne $audit.Wifi[1]})
Assert-ExpectedError 'OtherWifiLost' 'WIFI_POLICY_OTHER_INSTALLED_CAPABILITY_LOST' {Assert-BlueLiteWifiRemovalStep $known $caps $bad2}
Assert-ExpectedError 'WrongBuild' 'WIFI_POLICY_SOURCE_PROFILE_MISMATCH' {Get-BlueLiteWifiRemovalPlan '26200.12345' amd64 professional en-us $caps $source}
Assert-ExpectedError 'WrongArch' 'WIFI_POLICY_SOURCE_PROFILE_MISMATCH' {Get-BlueLiteWifiRemovalPlan '26300.10248' arm64 professional en-us $caps $source}
Assert-ExpectedError 'WrongEdition' 'WIFI_POLICY_SOURCE_PROFILE_MISMATCH' {Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 core en-us $caps $source}
Assert-ExpectedError 'WrongLanguage' 'WIFI_POLICY_SOURCE_PROFILE_MISMATCH' {Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional de-de $caps $source}
Assert-ExpectedError 'DuplicateCap' 'WIFI_POLICY_INVALID_CAPABILITY_INVENTORY' {Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us @($caps+$caps[0]) $source}
$badName=[pscustomobject]@{Name=' ';State='Installed'}
Assert-ExpectedError 'BlankCap' 'WIFI_POLICY_INVALID_CAPABILITY_INVENTORY' {Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us @($caps+$badName) $source}
Assert-ExpectedError 'DuplicateSource' 'WIFI_POLICY_INVALID_SOURCE_SET' {Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us $caps @($source+$source[0])}
Assert-ExpectedError 'UnsafeSource' 'WIFI_POLICY_INVALID_SOURCE_SET' {Get-BlueLiteWifiRemovalPlan '26300.10248' amd64 professional en-us $caps @($source+'..\bad.cab')}
$r=[pscustomobject]@{Status='PASS_FUNCTIONAL_FIXTURES_ONLY';PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');PSVersion=$PSVersionTable.PSVersion.ToString();Policy=[string](Get-ExecutionPolicy);RuleSHA=(Get-FileHash -LiteralPath $policy).Hash;HarnessSHA=(Get-FileHash -LiteralPath $PSCommandPath).Hash;CaseCount=$cases.Count;Cases=@($cases.ToArray());FinalProtected=$remaining;ImageMutation=$false;ActualBytesSaved=0;SourceQueueChanged=$false}
$r|ConvertTo-Json -Depth 5|Set-Content -LiteralPath $out -Encoding utf8
$r|ConvertTo-Json -Depth 5
"RECEIPT_SHA256=$((Get-FileHash -LiteralPath $out).Hash)"
