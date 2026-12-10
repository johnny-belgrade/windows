# Actual public wrapper source-only plans; no Build or converter binary execution.
[CmdletBinding()]param(
    [Parameter(Mandatory)][ValidateSet('9911','9974','10066','10075','10248','ForeignQueue','Manifest','Cache10248','ForeignCache','LegacyCache')][string]$Case,
    [Parameter(Mandatory)][ValidateSet('Execute','Verify')][string]$Mode
)
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$false
$root=$PSScriptRoot
$logs=Join-Path $root 'BlueLite_Logs'
$caseRoot=Join-Path $root ('Plan_'+$Case)
$receipt=Join-Path $logs ('Plan_'+$Case+'.json')
$qaPath=Join-Path $logs ('Plan_'+$Case+'_QA.json')
$zip=Join-Path $root 'BlueLite_Work\BlueLite_PRE_MAX_26300x_R055_OP29_v1.zip'
$zipSHA='2AB05FD2A3DEF275516BC9745DD55B084A89EBB6315E20CA9407EA8548D76509'
$auditPath='C:\work\logs\R055_20261121\OP24_20261210\SourceAudit.json'
$auditSHA='2955582BB1905A1561C7A74DBC692730D8C081A6FA12D0D4D2DE651BE8066417'
$srcRoot='C:\work\_UUP\_UUP_Originals'
$temp='C:\work\_UUP\temp'
$buildSuffix=if($Case -in 'ForeignQueue','Manifest','ForeignCache'){'9911'}elseif($Case -in 'Cache10248','LegacyCache'){'10248'}else{$Case}
$build='26300.'+$buildSuffix
$qSuffix=if($Case -eq 'ForeignQueue'){'10066'}else{$buildSuffix}
$queues=@{
'9911'=@('R049_OP06_SourcePlan_20261121\9911\BlueLite_WindowsQueue.original.aria2','557A19F740DE12BEE4FF5535F6159ED88BD88E8FAD39023A1212827CC555134F')
'9974'=@('R049_OP07_SourcePlan_20261121\9974\BlueLite_Logs\20261121T185729Z_edc642f7\OP45_20261121T1857296920724Z_92f6c92f_OriginalWindows_Frozen.aria2','32F035EEE5C685A78A3C078C82512DC90282C1DC209F3C44D68E3E8766AFCB96')
'10066'=@('R049_OP05_SourcePlan_20261121\10066\BlueLite_WindowsQueue.original.aria2','970D602A806213C8FD63922A8C039F646551911E5E269C9819CE98D08B155BF8')
'10075'=@('R049_OP08_SourcePlan_20261121\10075\BlueLite_Logs\20261121T185830Z_6d4b778c\OP45_20261121T1858314074184Z_33930440_OriginalWindows_Frozen.aria2','683960CC8C9BFDE13E6704829322CE1BAEA7A282C51DF41B5546E0D922E949F4')
'10248'=@('R055_OP14_10248_20261209\BlueLite_WindowsQueue.original.aria2','797F46EBDE2B4BF35BF577F7F5697203CA4DAAB2B9372D7F6E245FF9072D445A')
}
$modules=[ordered]@{
 'BlueLite_WifiPolicy_R055_OP24_v1.ps1'='1AE3EAC5408B87C3058BD5B8DA97940ABFD4598BA1D7CCA1C64D1D721FE21EAB'
 'BlueLite_WifiSourceBinding_R055_OP27_v2.ps1'='CFDD7DC8C4227CE803F9104AE404BA9C55335D46CDD7BD1E42DCCE35A6A566E4'
 'BlueLite_WifiApply_R055_OP26_v1.ps1'='895FE31EB3E32E25B6A45F767FA45AF106A0EDE3462229E503DEB9CBFD61DA68'
 'BlueLite_WifiStepQA_R055_OP26_v1.ps1'='C408DB674BBA92EE6215750F898EEAE0AB64C3869665B0674D28E281F81CA2A2'
 'BlueLite_PreDebloatWim.ps1'='FDA37B11C2EABA63377120206584E990BDAD29FD6D251D14B330CCBD25FD95E6'
}
function AssertBL([bool]$ok,[string]$why){if(!$ok){throw $why}}
function Get-BLCaseSHA([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function Get-BLVerifySHA([string]$p){
    $s=[IO.File]::OpenRead($p)
    $h=[Security.Cryptography.SHA256]::Create()
    try{[Convert]::ToHexString($h.ComputeHash($s))}finally{$h.Dispose();$s.Dispose()}
}
function Write-BLCaseReceipt([string]$p,$obj){
    $bytes=[Text.UTF8Encoding]::new($false).GetBytes(($obj|ConvertTo-Json -Depth 10)+[Environment]::NewLine)
    $f=[IO.File]::Open($p,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try{$f.Write($bytes,0,$bytes.Length)}finally{$f.Dispose()}
}
AssertBL ((Get-BLCaseSHA $zip) -ceq $zipSHA -and (Get-BLCaseSHA $auditPath) -ceq $auditSHA) 'BASELINE_HASH'
$audit=Get-Content -LiteralPath $auditPath -Raw|ConvertFrom-Json
$src=@($audit.Sources|Where-Object Build -ceq $build)
AssertBL ($src.Count -eq 1) 'ORIGINAL_SOURCE_COUNT'
$s=$src[0]
$qPath=Join-Path $temp $queues[$qSuffix][0]
$qSHA=$queues[$qSuffix][1]
$inputs=@(
 [pscustomobject]@{Original=(Join-Path $srcRoot $s.Zip);Relative=$s.Zip;SHA=$s.ZipSHA},
 [pscustomobject]@{Original=(Join-Path $srcRoot ($build+'_files\Files_List.txt'));Relative=($build+'_files\Files_List.txt');SHA=$s.ListSHA},
 [pscustomobject]@{Original=(Join-Path $srcRoot ($build+'_files\SHA-1_checksums_file.txt'));Relative=($build+'_files\SHA-1_checksums_file.txt');SHA=$s.ChecksumSHA},
 [pscustomobject]@{Original=(Join-Path $srcRoot ($build+'_files\File_renaming_script.cmd'));Relative=($build+'_files\File_renaming_script.cmd');SHA=$s.RenameSHA},
 [pscustomobject]@{Original=$qPath;Relative='BlueLite_WindowsQueue.original.aria2';SHA=$qSHA}
)
$positive=$Case -notin 'ForeignQueue','Manifest','ForeignCache','LegacyCache'
$cacheCase=$Case -in 'Cache10248','ForeignCache','LegacyCache'
$actualManifest='C:\work\_UUP\temp\R055_OP29_UniversalCache\BlueLite_Logs\ActualSourceCacheManifest.json'
$actualManifestSHA='34639E75C32DEAC5B25F3320E6E6F2E0A1DD0D0C1929F406F76DAC4FA8221DA4'
$helperSHA='CBC2215B5EF0C1F1B5438E13CDF85D152E858DD52A52FC73FDDA916B11BA1E8F'
if($cacheCase){AssertBL ((Get-BLCaseSHA $actualManifest) -ceq $actualManifestSHA) 'ACTUAL_CACHE_MANIFEST_SHA';$actualCache=Get-Content -LiteralPath $actualManifest -Raw|ConvertFrom-Json;$cacheCatalog=$actualCache.appsCatalogPath;$cacheCatalogSHA=Get-BLCaseSHA $cacheCatalog;$cachePath=if($Case -eq 'LegacyCache'){Join-Path $caseRoot 'LegacyManifestFixture.json'}else{$actualManifest}}
$expectedExit=if($positive){0}else{17}
if($Mode -eq 'Execute'){
    AssertBL (!(Test-Path -LiteralPath $caseRoot) -and !(Test-Path -LiteralPath $receipt)) 'CASE_ROOT_EXISTS'
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$caseRoot)
    foreach($input in $inputs){
        AssertBL ((Get-BLCaseSHA $input.Original) -ceq $input.SHA) 'ORIGINAL_INPUT_HASH'
        $dst=Join-Path $caseRoot $input.Relative
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst))
        [IO.File]::Copy($input.Original,$dst,$false)
        AssertBL ((Get-BLCaseSHA $dst) -ceq $input.SHA) 'COPY_HASH'
    }
    if($Case -eq 'Manifest'){
        [IO.File]::AppendAllText((Join-Path $caseRoot 'Engine\BlueLite\BlueLite_WifiPolicy_R055_OP24_v1.ps1'),([string][char]10)+'# OWNED NEGATIVE FIXTURE ONLY')
    }
    $cl=Join-Path $caseRoot 'BlueLite_Logs'
    [void][IO.Directory]::CreateDirectory($cl)
    $console=Join-Path $logs ('Plan_'+$Case+'_NativeConsole.log')
    if($cacheCase){
        if($Case -eq 'LegacyCache'){
            $variant=Get-Content -LiteralPath $actualManifest -Raw|ConvertFrom-Json
            $variant.schema='BlueLite.R043.OP211.ProposedWIMOnlySource137.v1'
            Write-BLCaseReceipt $cachePath $variant
        }
        & (Join-Path $caseRoot 'PRE_MAX.cmd') --plan-build $cachePath $cacheCatalog *> $console
    }else{
        & (Join-Path $caseRoot 'PRE_MAX.cmd') --plan-build *> $console
    }
    $exit=$LASTEXITCODE
    $runs=@(Get-ChildItem -LiteralPath $cl -Directory|ForEach-Object{Join-Path $_.FullName 'Run.json'}|Where-Object{Test-Path -LiteralPath $_ -PathType Leaf})
    AssertBL ($runs.Count -eq 1) 'RUN_RECEIPT_COUNT'
    $runPath=$runs[0]
    $run=Get-Content -LiteralPath $runPath -Raw|ConvertFrom-Json
    AssertBL ($exit -eq $expectedExit -and [int]$run.ChildExit -eq $exit -and $run.Mode -eq 'PlanBuild' -and $run.ImageAuthorizedInThisMode -eq $false) "UNEXPECTED_NATIVE_RESULT_$exit"
    $runDir=Split-Path -Parent $runPath
    $reportPath='';$reportSHA='';$inspectorPath='';$inspectorSHA='';$stage='';$reason='';$factoryPath='';$factorySHA='';$cacheReceipts=@();$usedCacheSHA='';$usedCatalogSHA=''
    if($Case -eq 'Manifest'){
        AssertBL ($run.Reason -match 'Package digest mismatch.*BlueLite_WifiPolicy_R055_OP24_v1\.ps1') 'MANIFEST_NEGATIVE_WRONG_REASON'
        AssertBL (@(Get-ChildItem -LiteralPath $runDir -Filter '*_SourceBuildPlan_Report.json' -File).Count -eq 0) 'MANIFEST_NEGATIVE_REACHED_CONTROLLER'
        $reason=$run.Reason
    }else{
        $reports=@(Get-ChildItem -LiteralPath $runDir -Filter '*_SourceBuildPlan_Report.json' -File)
        $inspects=@(Get-ChildItem -LiteralPath $runDir -Filter '*_IntegratedSourceInspect_v1.json' -File)
        AssertBL ($reports.Count -eq 1 -and $inspects.Count -eq 1) 'SOURCE_RECEIPT_COUNT'
        $reportPath=$reports[0].FullName;$reportSHA=Get-BLCaseSHA $reportPath
        $inspectorPath=$inspects[0].FullName;$inspectorSHA=Get-BLCaseSHA $inspectorPath
        $report=Get-Content -LiteralPath $reportPath -Raw|ConvertFrom-Json
        $inspect=Get-Content -LiteralPath $inspectorPath -Raw|ConvertFrom-Json
        if($positive){
            AssertBL ($report.Status -ceq 'SOURCE_FIRST_ORIGINAL_FACTORY_D4_BUILD_PLAN_PASS_NOT_IMAGE_EXECUTED' -and $report.Build -ceq $build -and $report.WindowsOriginalD4Rows -eq 98 -and $report.MetadataMode -ceq 'ORIGINAL_TRIAD' -and $report.SelectedVendorZipSHA256 -ceq $s.ZipSHA -and $report.OriginalSignedWindowsQueueSHA256 -ceq $qSHA -and $report.ImageRuntime -ceq 'NOT_RUN' -and $report.ConverterBinaryRuntime -ceq 'NOT_RUN') 'POSITIVE_REPORT'
            AssertBL ($inspect.Status -ceq 'SOURCE_ONLY_FACTORY_AND_ORIGINAL_D4_PASS' -and $inspect.FactoryExit -eq 0 -and $inspect.SourceD4GateExit -eq 0 -and $inspect.OriginalTriadCount -eq 98 -and $inspect.WindowsD4Count -eq 98 -and $inspect.OriginalQueueOrigin -ceq 'USER_ORIGINAL_QUEUE_ADJACENT' -and $inspect.UUPBinaryPayloadDownloads -eq 0 -and $inspect.WIMIsoVmMutation -eq $false) 'POSITIVE_INSPECTOR'
            AssertBL ($report.OriginalSourceReceiptSHA256 -ceq $inspectorSHA -and $report.Stage -ceq $inspect.DeepFactoryStage) 'REPORT_INSPECT_LINK'
            $stage=$report.Stage;$factoryPath=$inspect.RealFactoryReportPath;$factorySHA=Get-BLCaseSHA $factoryPath
            AssertBL ($factorySHA -ceq $inspect.RealFactoryReportSHA256) 'FACTORY_RECEIPT_LINK'
            foreach($n in $modules.Keys){AssertBL ((Get-BLCaseSHA (Join-Path $stage ('BlueLite\'+$n))) -ceq $modules[$n]) ('STAGED_MODULE_SHA '+$n)}
            AssertBL ((Get-BLCaseSHA (Join-Path $stage 'BlueLite_OP46_CacheSeed_v5.ps1')) -ceq $helperSHA) 'STAGED_CACHE_HELPER_SHA'
            if($Case -eq 'Cache10248'){
                AssertBL ($report.CacheManifestSHA256 -ceq $actualManifestSHA -and $report.OriginalAppsCatalogSHA256 -ceq $cacheCatalogSHA) 'PARENT_CACHE_PINS'
                $rs=@(Get-ChildItem -LiteralPath $runDir -Filter 'R055_OP29_CACHE_Audit_*_Receipt.json' -File)
                AssertBL ($rs.Count -eq 2) 'CACHE_AUDIT_RECEIPTS'
                $cacheReceipts=@(foreach($f in $rs){
                    $x=Get-Content -LiteralPath $f.FullName -Raw|ConvertFrom-Json
                    $count=if($x.Kind -eq 'Windows'){98}elseif($x.Kind -eq 'Apps'){2798}else{throw 'CACHE_KIND'}
                    AssertBL ($x.Status -ceq 'PASS_SOURCE_CACHE_AUDIT_NO_COPY' -and $x.SourceRows -eq 129 -and $x.AvailableRows -eq 129 -and $x.OriginalRows -eq $count -and $x.ActiveRows -eq $count -and $x.ManifestSHA256 -ceq $actualManifestSHA -and $x.FilesSeeded -eq 0 -and !$x.QueueModified -and !$x.ImageModified) 'CACHE_CHILD_AUDIT'
                    [pscustomobject]@{Kind=$x.Kind;Path=$f.FullName;SHA256=(Get-BLCaseSHA $f.FullName);OriginalRows=$count;Missing=$x.MissingCacheCanDownload}
                })
                AssertBL (@($cacheReceipts.Kind|Sort-Object -Unique).Count -eq 2) 'CACHE_AUDIT_KIND_CLOSURE'
                $usedCacheSHA=Get-BLCaseSHA $cachePath;$usedCatalogSHA=Get-BLCaseSHA $cacheCatalog
            }else{AssertBL ($report.OptionalSourceCache -like 'DISABLED*') 'NO_CACHE_DEFAULT'}

        }elseif($Case -in 'ForeignCache','LegacyCache'){
            $want=if($Case -eq 'ForeignCache'){'CACHE_SELECTED_VENDOR_ORIGINAL_ZIP_SHA_CHANGED'}else{'CACHE_DYNAMIC_SCHEMA_REQUIRED'}
            AssertBL ($inspect.Status -ceq 'SOURCE_ONLY_FACTORY_AND_ORIGINAL_D4_PASS' -and $report.Status -ceq 'BUILD_SOURCE_OR_IMAGE_DEPENDENCY_HOLD' -and $report.Reason -ceq $want -and $report.ImageRuntime -ceq 'NOT_RUN' -and $report.ConverterBinaryRuntime -ceq 'NOT_RUN') 'CACHE_NEGATIVE_WRONG_REASON'
            AssertBL (@(Get-ChildItem -LiteralPath $runDir -Filter 'R055_OP29_CACHE_Audit_*_Receipt.json' -File).Count -eq 0) 'CACHE_NEGATIVE_REACHED_CHILD'
            $reason=$report.Reason;$usedCacheSHA=Get-BLCaseSHA $cachePath;$usedCatalogSHA=Get-BLCaseSHA $cacheCatalog
        }else{
            AssertBL ($inspect.Status -ceq 'SOURCE_ONLY_DEPENDENCY_HOLD' -and @($inspect.Errors).Count -eq 1 -and $inspect.Errors[0] -match 'ORIGINAL_WINDOWS_QUEUE_UUID_OR_COUNT|ORIGINAL_VENDOR_D4_SOURCE_SHA1_MISMATCH') 'FOREIGN_QUEUE_WRONG_REASON'
            $reason=$inspect.Errors[0]
        }
    }
    foreach($input in $inputs){
        AssertBL ((Get-BLCaseSHA $input.Original) -ceq $input.SHA -and (Get-BLCaseSHA (Join-Path $caseRoot $input.Relative)) -ceq $input.SHA) 'POST_ORIGINAL_COPY_HASH'
    }
    $r=[pscustomobject]@{Status='PASS_EXPECTED_SOURCE_PLAN_RESULT';PID=$PID;Case=$Case;Build=$build;NativeExit=$exit;ExpectedExit=$expectedExit;CandidateSHA=$zipSHA;CaseRoot=$caseRoot;Inputs=$inputs;RunPath=$runPath;RunSHA=(Get-BLCaseSHA $runPath);ReportPath=$reportPath;ReportSHA=$reportSHA;InspectorPath=$inspectorPath;InspectorSHA=$inspectorSHA;FactoryPath=$factoryPath;FactorySHA=$factorySHA;Stage=$stage;ConsolePath=$console;ConsoleSHA=(Get-BLCaseSHA $console);Reason=$reason;CacheReceipts=$cacheReceipts;UsedCacheSHA=$usedCacheSHA;UsedCatalogSHA=$usedCatalogSHA;SourcePlanOnly=$true;ImageRuntime='NOT_RUN'}
    Write-BLCaseReceipt $receipt $r
    Write-Output ('PLAN_RESULT '+([pscustomobject]@{Case=$Case;Status=$r.Status;PID=$PID;Exit=$exit;Build=$build;ReceiptSHA=(Get-BLCaseSHA $receipt);Reason=$reason}|ConvertTo-Json -Compress))
}else{
    AssertBL (!(Test-Path -LiteralPath $qaPath) -and (Test-Path -LiteralPath $receipt)) 'VERIFY_RECEIPT_STATE'
    $r=Get-Content -LiteralPath $receipt -Raw|ConvertFrom-Json
    AssertBL ($r.Case -ceq $Case -and $r.Build -ceq $build -and $r.PID -ne $PID -and $r.Status -ceq 'PASS_EXPECTED_SOURCE_PLAN_RESULT' -and $r.NativeExit -eq $expectedExit -and $r.CandidateSHA -ceq (Get-BLVerifySHA $zip) -and $r.ImageRuntime -eq 'NOT_RUN') 'RECEIPT_SCOPE'
    foreach($input in $inputs){
        AssertBL ((Get-BLVerifySHA $input.Original) -ceq $input.SHA -and (Get-BLVerifySHA (Join-Path $caseRoot $input.Relative)) -ceq $input.SHA) 'FRESH_INPUT_HASH'
    }
    AssertBL ((Get-BLVerifySHA $r.RunPath) -ceq $r.RunSHA -and (Get-BLVerifySHA $r.ConsolePath) -ceq $r.ConsoleSHA) 'RUN_CONSOLE_SHA'
    $run=Get-Content -LiteralPath $r.RunPath -Raw|ConvertFrom-Json
    AssertBL ($run.ChildExit -eq $expectedExit -and $run.Mode -ceq 'PlanBuild' -and $run.ImageAuthorizedInThisMode -eq $false) 'FRESH_RUN_SCOPE'
    if($positive){
        AssertBL ((Get-BLVerifySHA $r.ReportPath) -ceq $r.ReportSHA -and (Get-BLVerifySHA $r.InspectorPath) -ceq $r.InspectorSHA -and (Get-BLVerifySHA $r.FactoryPath) -ceq $r.FactorySHA) 'FRESH_SOURCE_RECEIPT_SHA'
        $report=Get-Content -LiteralPath $r.ReportPath -Raw|ConvertFrom-Json
        $inspector=Get-Content -LiteralPath $r.InspectorPath -Raw|ConvertFrom-Json
        $factory=Get-Content -LiteralPath $r.FactoryPath -Raw|ConvertFrom-Json
        AssertBL ($report.Status -ceq 'SOURCE_FIRST_ORIGINAL_FACTORY_D4_BUILD_PLAN_PASS_NOT_IMAGE_EXECUTED' -and $report.Build -ceq $build -and $report.OriginalSignedWindowsQueueSHA256 -ceq $qSHA -and $report.WindowsOriginalD4Rows -eq 98 -and $report.ImageRuntime -ceq 'NOT_RUN' -and $report.ConverterBinaryRuntime -ceq 'NOT_RUN' -and $inspector.OriginalQueueOrigin -ceq 'USER_ORIGINAL_QUEUE_ADJACENT' -and $inspector.SourceD4GateExit -eq 0 -and $factory.status -ceq 'PASS' -and $factory.build -ceq $build -and $factory.image_modified -eq $false -and $factory.download_started -eq $false) 'FRESH_PLAN_CLOSURE'
        foreach($n in $modules.Keys){AssertBL ((Get-BLVerifySHA (Join-Path $r.Stage ('BlueLite\'+$n))) -ceq $modules[$n]) ('FRESH_STAGE_MODULE_SHA '+$n)}
        AssertBL ((Get-BLVerifySHA (Join-Path $r.Stage 'BlueLite_OP46_CacheSeed_v5.ps1')) -ceq $helperSHA) 'FRESH_STAGED_CACHE_HELPER'
        if($Case -eq 'Cache10248'){
            AssertBL ($r.UsedCacheSHA -ceq (Get-BLVerifySHA $actualManifest) -and $r.UsedCatalogSHA -ceq (Get-BLVerifySHA $cacheCatalog) -and @($r.CacheReceipts).Count -eq 2 -and $report.CacheManifestSHA256 -ceq $actualManifestSHA) 'FRESH_CACHE_PINS'
            foreach($row in $r.CacheReceipts){
                AssertBL ((Get-BLVerifySHA $row.Path) -ceq $row.SHA256) 'FRESH_CACHE_RECEIPT_SHA'
                $x=Get-Content -LiteralPath $row.Path -Raw|ConvertFrom-Json
                AssertBL ($x.Kind -ceq $row.Kind -and $x.OriginalRows -eq $row.OriginalRows -and $x.ActiveRows -eq $row.OriginalRows -and $x.SourceRows -eq 129 -and $x.AvailableRows -eq 129 -and $x.ManifestSHA256 -ceq $actualManifestSHA -and $x.Status -ceq 'PASS_SOURCE_CACHE_AUDIT_NO_COPY' -and $x.FilesSeeded -eq 0 -and !$x.ImageModified -and !$x.QueueModified) 'FRESH_CACHE_CHILD'
            }
        }else{AssertBL ($report.OptionalSourceCache -like 'DISABLED*') 'FRESH_NO_CACHE_DEFAULT'}

    }elseif($Case -eq 'Manifest'){
        AssertBL ($run.Reason -ceq $r.Reason -and $run.Reason -match 'Package digest mismatch.*BlueLite_WifiPolicy_R055_OP24_v1\.ps1') 'FRESH_MANIFEST_NEGATIVE'
    }elseif($Case -in 'ForeignCache','LegacyCache'){
        AssertBL ((Get-BLVerifySHA $r.ReportPath) -ceq $r.ReportSHA -and (Get-BLVerifySHA $r.InspectorPath) -ceq $r.InspectorSHA -and (Get-BLVerifySHA $cachePath) -ceq $r.UsedCacheSHA -and (Get-BLVerifySHA $cacheCatalog) -ceq $r.UsedCatalogSHA) 'FRESH_CACHE_NEGATIVE_SHA'
        $report=Get-Content -LiteralPath $r.ReportPath -Raw|ConvertFrom-Json
        $inspect=Get-Content -LiteralPath $r.InspectorPath -Raw|ConvertFrom-Json
        $want=if($Case -eq 'ForeignCache'){'CACHE_SELECTED_VENDOR_ORIGINAL_ZIP_SHA_CHANGED'}else{'CACHE_DYNAMIC_SCHEMA_REQUIRED'}
        AssertBL ($inspect.Status -ceq 'SOURCE_ONLY_FACTORY_AND_ORIGINAL_D4_PASS' -and $report.Status -ceq 'BUILD_SOURCE_OR_IMAGE_DEPENDENCY_HOLD' -and $report.Reason -ceq $want -and $r.Reason -ceq $want -and $report.ImageRuntime -ceq 'NOT_RUN' -and $report.ConverterBinaryRuntime -ceq 'NOT_RUN') 'FRESH_CACHE_NEGATIVE'
    }else{
        AssertBL ((Get-BLVerifySHA $r.ReportPath) -ceq $r.ReportSHA -and (Get-BLVerifySHA $r.InspectorPath) -ceq $r.InspectorSHA) 'FRESH_NEGATIVE_RECEIPT_SHA'
        $inspector=Get-Content -LiteralPath $r.InspectorPath -Raw|ConvertFrom-Json
        AssertBL ($inspector.Status -ceq 'SOURCE_ONLY_DEPENDENCY_HOLD' -and $inspector.Errors[0] -ceq $r.Reason -and $r.Reason -match 'ORIGINAL_WINDOWS_QUEUE_UUID_OR_COUNT|ORIGINAL_VENDOR_D4_SOURCE_SHA1_MISMATCH') 'FRESH_FOREIGN_QUEUE_NEGATIVE'
    }
    $q=[pscustomobject]@{Status='PASS_INDEPENDENT_SOURCE_PLAN_QA';PID=$PID;Case=$Case;Build=$build;NativeExit=$expectedExit;ReceiptSHA=(Get-BLVerifySHA $receipt);CandidateSHA=$zipSHA;SourceInputs=5;StagedModuleHashes=if($positive){6}else{0};CacheChildReceipts=@($r.CacheReceipts).Count;ImageRuntime='NOT_RUN';Reason=$r.Reason}
    Write-BLCaseReceipt $qaPath $q
    Write-Output ('PLAN_QA '+([pscustomobject]@{Case=$Case;Status=$q.Status;PID=$PID;Exit=$expectedExit;ReceiptSHA=$q.ReceiptSHA;QASHA=(Get-BLVerifySHA $qaPath);Reason=$q.Reason}|ConvertTo-Json -Compress))
}
