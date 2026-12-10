# Read-only early gate candidate. No servicing, rollback or runtime authorization.
Set-StrictMode -Version Latest
function Get-BL36RevalidatedPlan {
 param([string]$ReceiptPath,[string]$ReceiptSHA,[string]$Stage,[string]$OriginalArchive,[string]$ArchiveSHA,[string]$RunId,[string]$Nonce)
 Assert-BL35Hash $ReceiptPath $ReceiptSHA
 $r=Get-Content -LiteralPath $ReceiptPath -Raw|ConvertFrom-Json
 if($r.Operation -cne 'OP36_B1_PHYSICAL01' -or $r.Status -cne 'PASS' -or $r.Stage -cne $Stage -or $r.RunId -cne $RunId -or $r.Nonce -cne $Nonce){throw 'EARLY_PARENT_BINDING'}
 $old=$r.Receipt
 if($old.Schema -cne 'BlueLite.OP36.SourceReceipt.v1' -or $old.Status -cne 'PASS_PHYSICAL_SOURCE_ONLY' -or $old.RuntimeAuthority -or $old.RunId -cne $RunId -or $old.Nonce -cne $Nonce -or $old.ParentArchiveSHA -cne $ArchiveSHA){throw 'EARLY_RECEIPT_CONTRACT'}
 foreach($p in $old.Pins){Assert-BL35Hash $p.Path $p.SHA256}
 foreach($f in $old.Plan.Files){Assert-BL35Hash (Join-Path $Stage $f.Relative) $f.SHA256}
 $now=Get-BL36SourceReceipt -Stage $Stage -OriginalArchive $OriginalArchive -ArchiveSHA $ArchiveSHA -RunId $RunId -Nonce $Nonce
 if($now.UUID -cne $old.UUID -or $now.Build -cne $old.Build -or $now.PhysicalQueue.Count -ne $old.PhysicalQueue.Count){throw 'EARLY_SOURCE_MISMATCH'}
 foreach($key in @('Pins','PhysicalQueue')){
  $a=@($old.$key|ForEach-Object{"$($_.Path)|$($_.SHA256)"}|Sort-Object)
  $b=@($now.$key|ForEach-Object{"$($_.Path)|$($_.SHA256)"}|Sort-Object)
  if($a.Count -ne $b.Count -or @(Compare-Object $a $b -CaseSensitive).Count){throw "EARLY_SET_MISMATCH $key"}
 }
 $a=@($old.Plan.Files|ForEach-Object{"$($_.Relative)|$($_.Bytes)|$($_.SHA256)"}|Sort-Object)
 $b=@($now.Plan.Files|ForEach-Object{"$($_.Relative)|$($_.Bytes)|$($_.SHA256)"}|Sort-Object)
 if($a.Count -ne $b.Count -or @(Compare-Object $a $b -CaseSensitive).Count){throw 'EARLY_TREE_MISMATCH'}
 $a=@($old.Plan.Expected|ForEach-Object FullName|Sort-Object)
 $b=@($now.Plan.Expected|ForEach-Object FullName|Sort-Object)
 if($a.Count -ne $b.Count -or @(Compare-Object $a $b -CaseSensitive).Count){throw 'EARLY_IDENTITY_MISMATCH'}
 $now
}
function Test-BL36HistoricalEarlyInventory {
 param([object]$Revalidated,[string]$InventoryPath,[string]$InventorySHA)
 if($Revalidated.Status -cne 'PASS_PHYSICAL_SOURCE_ONLY' -or $Revalidated.RuntimeAuthority){throw 'EARLY_SOURCE_ONLY_REQUIRED'}
 Assert-BL35Hash $InventoryPath $InventorySHA
 $inv=Get-Content -LiteralPath $InventoryPath -Raw|ConvertFrom-Json
 if($inv.Build -cne $Revalidated.Build -or $inv.Phase -ine 'before'){throw 'EARLY_INVENTORY_PROFILE'}
 $verdict=Assert-BLStageAppxInventory $Revalidated.Plan @($inv.ProvisionedApps)
 [pscustomobject]@{Status='PASS_HISTORICAL_EARLY_INVENTORY_ONLY';RunId=$Revalidated.RunId;Build=$Revalidated.Build;InventorySHA=$InventorySHA;Required=$verdict.Required;InventoryCount=$verdict.InventoryCount;RuntimeAuthority=$false;NativeObservation='NOT_RUN'}
}
function Assert-BL36OwnedPath([string]$Root,[string]$Path,[string]$Relative){
 $r=[IO.Path]::GetFullPath($Root).TrimEnd([char]92)
 $p=[IO.Path]::GetFullPath($Path).TrimEnd([char]92)
 if($r -ine $Root -or !$r.StartsWith('C:\work\',[StringComparison]::OrdinalIgnoreCase) -or $r.Length -gt 96 -or $p -ine $Path -or $p -ine (Join-Path $r $Relative)){throw 'EARLY_OWNED_PATH'}
 for($n=Get-Item -LiteralPath $p -Force -ErrorAction Stop;$null -ne $n;$n=if($n -is [IO.FileInfo]){$n.Directory}else{$n.Parent}){if($n.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'EARLY_OWNED_REPARSE'}}
}
function Get-BL36NativeMountedAppxObservation {
 # Native observation draft. No caller currently creates the prerequisite receipt.
 # Invoke only in a separately authorized native session; NOT a source-only fixture.
 param([string]$PreMountReceipt,[string]$PreMountSHA,[string]$Root,[string]$RunId,[string]$Nonce,[string]$MountPath,[string]$ImagePath,[int]$Index,[object]$SourcePlan)
 Assert-BL35Hash $PreMountReceipt $PreMountSHA
 $parent=Get-Content -LiteralPath $PreMountReceipt -Raw|ConvertFrom-Json
 if($parent.Schema -cne 'BlueLite.OP36.PreMount.v1' -or $parent.Status -cne 'PARENT_NATIVE_BASELINE_PASS' -or $parent.RunId -cne $RunId -or $parent.Nonce -cne $Nonce -or $parent.Root -ine $Root -or $parent.MountPath -ine $MountPath -or $parent.ImagePath -ine $ImagePath -or $parent.Index -ne $Index -or $Index -lt 1 -or $parent.TargetPreviouslyPresent -ne $false -or $SourcePlan.RunId -cne $RunId -or $SourcePlan.Nonce -cne $Nonce){throw 'EARLY_NATIVE_BASELINE'}
 # A historical source receipt must never satisfy a native gate.
 if($SourcePlan.Schema -cne 'BlueLite.OP36.NativeRunSource.v1' -or $SourcePlan.Status -cne 'PASS_NATIVE_SOURCE_BOUND' -or $SourcePlan.WindowsPayloadBytesVerified -ne $true){throw 'EARLY_NATIVE_SOURCE_NOT_PROVEN'}
 Assert-BL36OwnedPath $Root $MountPath 'M'
 Assert-BL36OwnedPath $Root $ImagePath 'ISOFOLDER\sources\install.wim'
 $baseline=[datetimeoffset]::Parse($parent.ObservedUtc)
 if($baseline -gt [datetimeoffset]::UtcNow){throw 'EARLY_NATIVE_BASELINE_TIME'}
 function Get-ExactObservation {
  $items=@(Get-WindowsImage -Mounted -ErrorAction Stop)
  $hits=@($items|Where-Object{[string]$_.Path -ieq $MountPath -or [string]$_.ImagePath -ieq $ImagePath})
  if($hits.Count -ne 1){throw 'EARLY_NATIVE_OBSERVATION_COUNT'}
  $v=$hits[0]
  if([string]$v.Path -ine $MountPath -or [string]$v.ImagePath -ine $ImagePath -or [int]$v.ImageIndex -ne $Index -or [string]$v.MountStatus -ine 'Ok' -or [string]$v.MountMode -ine 'ReadWrite'){throw 'EARLY_NATIVE_OBSERVATION_STATE'}
  [pscustomobject]@{Utc=[datetimeoffset]::UtcNow.ToString('o');Path=[string]$v.Path;ImagePath=[string]$v.ImagePath;Index=[int]$v.ImageIndex;Status=[string]$v.MountStatus;Mode=[string]$v.MountMode}
 }
 $before=Get-ExactObservation
 $apps=@(Get-AppxProvisionedPackage -Path $MountPath -ErrorAction Stop)
 $after=Get-ExactObservation
 $verdict=Assert-BLStageAppxInventory $SourcePlan.Plan $apps
 [pscustomobject]@{Status='PASS_READ_ONLY_NATIVE_OBSERVATION';RunId=$RunId;Nonce=$Nonce;Before=$before;After=$after;Inventory=$verdict;RuntimeAuthority=$false;Rollback='NOT_PERFORMED'}
}
