# Source-only workspace reservation. No native image operation.
Set-StrictMode -Version Latest
function Get-BL37ParentReceipt {
 param([string]$Receipt,[string]$ReceiptSHA,[string]$QA,[string]$QASHA)
 Assert-BL35Hash $Receipt $ReceiptSHA;Assert-BL35Hash $QA $QASHA
 $r=Get-Content -LiteralPath $Receipt -Raw|ConvertFrom-Json
 $q=Get-Content -LiteralPath $QA -Raw|ConvertFrom-Json
 $v=$r.Receipt
 if($r.Operation -cne 'OP37_B1_REHASH01' -or $r.Status -cne 'PASS' -or $v.Schema -cne 'BlueLite.OP37.CompletePayload.v1' -or $v.Status -cne 'PASS_COMPLETE_HISTORICAL_PAYLOAD_REHASH' -or $v.RuntimeAuthority -or !$v.WindowsPayloadBytesVerified -or $r.RunId -cne $v.RunId -or $r.Nonce -cne $v.Nonce -or $q.Status -cne 'PASS_INDEPENDENT_FULL_BYTE_REHASH' -or $q.ReceiptSHA -cne $ReceiptSHA -or $q.ProducerPID -ne $r.PID -or $q.PID -eq $r.PID -or $q.UniqueFiles -ne $v.UniqueFiles -or $q.Bytes -ne $v.Bytes -or $q.RuntimeAuthority){throw 'WORK_PARENT_PROOF'}
 $r
}
function Assert-BL37CanonicalDirectory([string]$Path){
 $p=[IO.Path]::GetFullPath($Path).TrimEnd([char]92)
 if($p -cne $Path -or !$p.StartsWith('C:\work\',[StringComparison]::OrdinalIgnoreCase)){throw 'WORK_PATH_SCOPE'}
 for($n=Get-Item -LiteralPath $p -Force -ErrorAction Stop;$null -ne $n;$n=$n.Parent){if($n -isnot [IO.DirectoryInfo] -or ($n.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'WORK_REPARSE_OR_TYPE'}}
}
function New-BL37Workspace {
 param([string]$Base,[string]$Receipt,[string]$ReceiptSHA,[string]$QA,[string]$QASHA,[string]$RunId,[string]$Nonce)
 $parent=Get-BL37ParentReceipt $Receipt $ReceiptSHA $QA $QASHA
 Assert-BL37CanonicalDirectory $Base
 if($RunId -cnotmatch '^[0-9a-f]{32}$' -or $Nonce -cnotmatch '^[A-F0-9]{32}$' -or $RunId -ceq $parent.RunId -or $Nonce -ceq $parent.Nonce){throw 'WORK_RUN_ID'}
 $root=Join-Path $Base ('W'+$RunId.Substring(0,12))
 if($root.Length -gt 96 -or (Test-Path -LiteralPath $root)){throw 'WORK_ROOT_EXISTS_OR_LONG'}
 $null=New-Item -ItemType Directory -Path $root -ErrorAction Stop
 Assert-BL37CanonicalDirectory $root
 foreach($name in @('M','S','BlueLite_Logs')){$null=New-Item -ItemType Directory -Path (Join-Path $root $name) -ErrorAction Stop}
 $v=[ordered]@{Schema='BlueLite.OP37.WorkspaceReservation.v1';Status='PASS_RESERVED_EMPTY_WORKSPACE';Root=$root;RunId=$RunId;Nonce=$Nonce;ParentRunId=$parent.RunId;ParentReceipt=$Receipt;ParentReceiptSHA=$ReceiptSHA;ParentQA=$QA;ParentQASHA=$QASHA;Build=$parent.Receipt.Build;UUID=$parent.Receipt.UUID;CreatedUtc=[datetimeoffset]::UtcNow.ToString('o');OwnerPID=$PID;MountPath=(Join-Path $root 'M');ScratchPath=(Join-Path $root 'S');ExpectedImage=(Join-Path $root 'ISOFOLDER\sources\install.wim');NativeBaseline='NOT_RUN';RuntimeAuthority=$false}
 $p=Join-Path $root 'BlueLite_Logs\Reservation.json'
 $bytes=[Text.Encoding]::UTF8.GetBytes(($v|ConvertTo-Json -Depth 8))
 $f=[IO.File]::Open($p,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None);try{$f.Write($bytes,0,$bytes.Length)}finally{$f.Dispose()}
 [pscustomobject]@{Root=$root;Receipt=$p;SHA256=(Get-FileHash -LiteralPath $p).Hash;RunId=$RunId;Nonce=$Nonce}
}
function Assert-BL37Workspace {
 param([string]$Reservation,[string]$ReservationSHA,[string]$Base,[string]$RunId,[string]$Nonce,[string]$ParentSHA,[string]$ParentQASHA)
 Assert-BL35Hash $Reservation $ReservationSHA
 $r=Get-Content -LiteralPath $Reservation -Raw|ConvertFrom-Json
 if($r.Schema -cne 'BlueLite.OP37.WorkspaceReservation.v1' -or $r.Status -cne 'PASS_RESERVED_EMPTY_WORKSPACE' -or $r.RunId -cne $RunId -or $r.Nonce -cne $Nonce -or $r.ParentReceiptSHA -cne $ParentSHA -or $r.ParentQASHA -cne $ParentQASHA -or $r.RuntimeAuthority){throw 'WORK_RESERVATION_BINDING'}
 $parent=Get-BL37ParentReceipt $r.ParentReceipt $ParentSHA $r.ParentQA $ParentQASHA
 if($r.ParentRunId -cne $parent.RunId -or $r.Build -cne $parent.Receipt.Build -or $r.UUID -cne $parent.Receipt.UUID){throw 'WORK_SOURCE_BINDING'}
 Assert-BL37CanonicalDirectory $Base
 $root=Join-Path $Base ('W'+$RunId.Substring(0,12))
 if($r.Root -cne $root -or $Reservation -cne (Join-Path $root 'BlueLite_Logs\Reservation.json') -or $r.MountPath -cne (Join-Path $root 'M') -or $r.ScratchPath -cne (Join-Path $root 'S') -or $r.ExpectedImage -cne (Join-Path $root 'ISOFOLDER\sources\install.wim')){throw 'WORK_TARGET_BINDING'}
 Assert-BL37CanonicalDirectory $root
 $children=@(Get-ChildItem -LiteralPath $root -Force|ForEach-Object Name|Sort-Object)
 if(($children -join '|') -cne 'BlueLite_Logs|M|S'){throw 'WORK_EXTRA_ROOT'}
 foreach($n in @('M','S','BlueLite_Logs')){Assert-BL37CanonicalDirectory (Join-Path $root $n)}
 foreach($n in @('M','S')){if(@(Get-ChildItem -LiteralPath (Join-Path $root $n) -Force).Count){throw 'WORK_TARGET_NOT_EMPTY'}}
 if(Test-Path -LiteralPath $r.ExpectedImage){throw 'WORK_IMAGE_PRESENT'}
 $r
}
