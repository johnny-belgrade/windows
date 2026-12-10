# R055 OP26: called only by the existing owned PRE_MAX offline servicing hook.
# Dot-sourcing this file defines functions only. No registry/live-host actions.
function New-BlueLiteWifiJson([string]$Path,$Value){
    $bytes=[Text.UTF8Encoding]::new($false).GetBytes(($Value|ConvertTo-Json -Depth 10)+[Environment]::NewLine)
    $f=[IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try{$f.Write($bytes,0,$bytes.Length)}finally{$f.Dispose()}
}
function Get-BlueLiteWifiNativeInventory([string]$Mount){
    @(Get-WindowsCapability -Path $Mount -ErrorAction Stop|ForEach-Object{
        [pscustomobject]@{Name=[string]$_.Name;State=[string]$_.State}
    })
}
function Invoke-BlueLiteWifiPlan {
    param([Parameter(Mandatory)][string]$Mount,
          [Parameter(Mandatory)]$Plan,
          [Parameter(Mandatory)]$Binding,
          [Parameter(Mandatory)][string]$EvidenceRoot,
          [Parameter(Mandatory)][string]$VerifierPath)
    $ErrorActionPreference='Stop'
    $PSNativeCommandUseErrorActionPreference=$false
    $mountFull=[IO.Path]::GetFullPath($Mount)
    if($Plan.Build -cne $Binding.Build -or $Binding.SafeSkipDownload -ne 0 -or
       $Plan.SourceQueuePolicy -cne 'KEEP_ORIGINAL_WINDOWS_QUEUE'){throw 'WIFI_APPLY_BINDING'}
    if(Test-Path -LiteralPath $EvidenceRoot){throw 'WIFI_APPLY_EVIDENCE_EXISTS'}
    [void][IO.Directory]::CreateDirectory($EvidenceRoot)
    $approved=Get-BlueLiteWifiIdentityMap
    $targets=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach($name in @($Plan.Targets)){
        if(!$approved.ContainsKey($name) -or $approved[$name] -notin $Binding.Names -or !$targets.Add($name)){
            throw 'WIFI_APPLY_UNREVIEWED_TARGET'
        }
    }
    $actual=@(Get-BlueLiteWifiNativeInventory $mountFull)
    $freshPlan=Get-BlueLiteWifiRemovalPlan $Binding.Build $Binding.Architecture $Binding.Edition $Binding.Language $actual @($Binding.Names)
    if(!$targets.SetEquals([string[]]@($freshPlan.Targets))){throw 'WIFI_APPLY_PLAN_DRIFT'}
    if(@(Compare-Object -ReferenceObject @($Plan.ProtectedInstalled) -DifferenceObject @($freshPlan.ProtectedInstalled)).Count -ne 0){
        throw 'WIFI_APPLY_PROTECTED_DRIFT'
    }
    New-BlueLiteWifiJson (Join-Path $EvidenceRoot 'Plan.json') ([ordered]@{Schema='BlueLite.Wifi.Plan.v1';PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');Source=$Binding;Plan=$Plan})
    $pwsh=Join-Path $PSHOME 'pwsh.exe'
    if(!(Test-Path -LiteralPath $pwsh -PathType Leaf) -or !(Test-Path -LiteralPath $VerifierPath -PathType Leaf)){throw 'WIFI_APPLY_VERIFIER_MISSING'}
    $steps=[Collections.Generic.List[object]]::new()
    $i=0
    foreach($target in @($Plan.Targets)){
        $i++
        $stem='Step{0:D2}' -f $i
        $beforePath=Join-Path $EvidenceRoot ($stem+'-Before.json')
        $nativePath=Join-Path $EvidenceRoot ($stem+'-Native.json')
        $stdout=Join-Path $EvidenceRoot ($stem+'-DISM.log')
        $qaPath=Join-Path $EvidenceRoot ($stem+'-FreshQA.json')
        $console=Join-Path $EvidenceRoot ($stem+'-Verifier.log')
        $before=@(Get-BlueLiteWifiNativeInventory $mountFull)
        $pre=Get-BlueLiteCapabilityMap $before
        if(!$pre.ContainsKey($target) -or $pre[$target] -cne 'Installed'){throw "WIFI_APPLY_TARGET_DRIFT: $target"}
        New-BlueLiteWifiJson $beforePath ([ordered]@{Schema='BlueLite.Wifi.Before.v1';PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');Mount=$mountFull;Name=$target;Capabilities=$before})
        & dism.exe /English ("/Image:"+$mountFull) /Remove-Capability ("/CapabilityName:"+$target) *> $stdout
        $code=$LASTEXITCODE
        New-BlueLiteWifiJson $nativePath ([ordered]@{Schema='BlueLite.Wifi.Native.v1';PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');Mount=$mountFull;Name=$target;ExitCode=$code;BeforeSHA256=(Get-FileHash -LiteralPath $beforePath).Hash;StdoutPath=$stdout;StdoutSHA256=(Get-FileHash -LiteralPath $stdout).Hash})
        if($code -ne 0){throw "WIFI_APPLY_NATIVE_HOLD: $target exit=$code"}
        & $pwsh -NoLogo -NoProfile -NonInteractive -File $VerifierPath -Mount $mountFull -BeforePath $beforePath -NativePath $nativePath -QAPath $qaPath *> $console
        $qaExit=$LASTEXITCODE
        if($qaExit -ne 0 -or !(Test-Path -LiteralPath $qaPath -PathType Leaf)){throw "WIFI_APPLY_FRESH_QA_HOLD: $target exit=$qaExit"}
        $q=Get-Content -LiteralPath $qaPath -Raw|ConvertFrom-Json
        if($q.Schema -cne 'BlueLite.Wifi.FreshQA.v1' -or $q.Status -cne 'PASS' -or [int]$q.PID -eq $PID -or
           [int]$q.ParentPID -ne $PID -or $q.Name -cne $target -or $q.Mount -ine $mountFull -or
           $q.PhysicalPostState -cne 'NotPresent' -or $q.OtherPreviouslyInstalledRetained -ne $true -or
           $q.NativeSHA256 -ine (Get-FileHash -LiteralPath $nativePath).Hash -or
           $q.BeforeSHA256 -ine (Get-FileHash -LiteralPath $beforePath).Hash){
            throw "WIFI_APPLY_QA_RECEIPT_HOLD: $target"
        }
        $steps.Add([pscustomobject]@{Name=$target;NativeSHA256=$q.NativeSHA256;FreshQASHA256=(Get-FileHash -LiteralPath $qaPath).Hash;FreshPID=$q.PID})
        Write-Host "WIFI_NATIVE_AND_FRESH_QA_PASS $i/$($Plan.Targets.Count) $target"
    }
    $null=Assert-BlueLiteWifiFinalState $Plan @(Get-BlueLiteWifiNativeInventory $mountFull)
    if($steps.Count -ne $targets.Count){throw 'WIFI_APPLY_STEP_CLOSURE'}
    New-BlueLiteWifiJson (Join-Path $EvidenceRoot 'Outcome.json') ([ordered]@{Schema='BlueLite.Wifi.Outcome.v1';Status='PASS_NATIVE_AND_FRESH_STEPS';PID=$PID;UTC=[DateTime]::UtcNow.ToString('o');TargetCount=$targets.Count;Steps=@($steps.ToArray());PlanSHA256=(Get-FileHash -LiteralPath (Join-Path $EvidenceRoot 'Plan.json')).Hash;SourceQueueModified=$false;SetupDriverPolicy='Boot.wim unchanged; if hardware requires an omitted OEM driver, supply manufacturer-signed INF through Windows Setup Load driver or install after setup.'})
}
