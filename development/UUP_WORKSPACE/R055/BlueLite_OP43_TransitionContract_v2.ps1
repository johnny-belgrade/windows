# Pure evidence reducer; observations supplied by callers are not native proof or mutation authority.
Set-StrictMode -Version Latest
function Convert-BL43UTC([object]$Value){
 if($Value -is [datetimeoffset]){return $Value.ToUniversalTime()}
 if($Value -is [datetime]){
  if($Value.Kind -eq [DateTimeKind]::Unspecified){throw 'T43_TIME_KIND'}
  return ([datetimeoffset]$Value).ToUniversalTime()
 }
 if($Value -isnot [string] -or $Value -cnotmatch '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,7})?(?:Z|[+-]\d{2}:\d{2})$'){throw 'T43_TIME_FORMAT'}
 [datetimeoffset]::Parse($Value,[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None).ToUniversalTime()
}
function Assert-BL43SHA([string]$Value){
 if($Value -cnotmatch '^[A-F0-9]{64}$' -or $Value -eq ('0'*64)){throw 'T43_SHA'}
}
function New-BL43State([object]$Context,[object]$ExportObservation,[string]$ExportSHA){
 Assert-BL43SHA $ExportSHA
 foreach($v in @($Context.ParentSHA,$Context.SortedSHA,$Context.MetadataSHA,$Context.ConverterSHA,$Context.ToolSHA)){Assert-BL43SHA $v}
 if($Context.RunId -cnotmatch '^[a-f0-9]{32}$' -or $Context.RunId -eq ('0'*32) -or $Context.Nonce -cnotmatch '^[A-F0-9]{32}$' -or $Context.Nonce -eq ('0'*32) -or $Context.Build -cnotmatch '^26300\.\d+$'){throw 'T43_CONTEXT'}
 if($Context.Root -cne [IO.Path]::GetFullPath($Context.Root).TrimEnd([char]92) -or $Context.Root -notmatch '^[A-Za-z]:\\[^:]+$' -or $Context.Image -cne (Join-Path $Context.Root 'ISOFOLDER\sources\install.wim')){throw 'T43_ROOT'}
 Assert-BL43SHA $ExportObservation.ImageSHA
 if($ExportObservation.State -cne 'Baseline' -or $ExportObservation.Kind -cne 'Install' -or $ExportObservation.Root -cne $Context.Root -or $ExportObservation.Image -cne $Context.Image -or $ExportObservation.Target -cne (Join-Path $Context.Root 'M') -or $ExportObservation.Index -ne 1 -or $ExportObservation.TargetCount -ne 0 -or $ExportObservation.DirectoryEntries -ne 0 -or $ExportObservation.Metadata.Count -ne 1 -or $ExportObservation.Metadata[0].IndexCount -ne 1 -or $ExportObservation.Metadata[0].Edition -ine 'Professional' -or $ExportObservation.Metadata[0].Architecture -ne 9){throw 'T43_EXPORT'}
 [pscustomobject]@{Schema='BlueLite.OP43.State.v1';Context=$Context;ExportSHA=$ExportSHA;Sequence=0;LastUTC=(Convert-BL43UTC $ExportObservation.CompletedUTC).ToString('o');Phase='Idle';Kind='';Attempt='';Attempts=@();AttemptCommits=0;AttemptAppx=$false;Pending='';InstallSHA=$ExportObservation.ImageSHA;RecoverySHA='';RecoveryIndices=0;InstallCommits=0;AppxCommitted=$false;SetupSHA='';Failed=$false;Sealed=$false;RuntimeAuthority=$false}
}
function Invoke-BL43Transition([object]$State,[object]$Event){
 $s=$State|ConvertTo-Json -Depth 20|ConvertFrom-Json
 $c=$s.Context
 if($s.Schema -cne 'BlueLite.OP43.State.v1' -or $s.RuntimeAuthority -ne $false -or $s.Failed -or $s.Sealed){throw 'T43_TERMINAL'}
 if($Event.Sequence -ne ($s.Sequence+1) -or $Event.RunId -cne $c.RunId -or $Event.Nonce -cne $c.Nonce -or $Event.ExportSHA -cne $s.ExportSHA -or $Event.ParentSHA -cne $c.ParentSHA -or $Event.SortedSHA -cne $c.SortedSHA){throw 'T43_BINDING'}
 $time=(Convert-BL43UTC $Event.UTC)
 if($time -lt (Convert-BL43UTC $s.LastUTC)){throw 'T43_TIME'}
 $s.Sequence=$Event.Sequence;$s.LastUTC=$time.ToString('o')
 if($Event.Action -ceq 'Failure'){
  if([int]$Event.NativeExit -eq 0 -or [string]::IsNullOrWhiteSpace($Event.Error)){throw 'T43_FAILURE'}
  $s.Failed=$true;$s.Phase='Failed';return $s
 }
 if([int]$Event.NativeExit -ne 0){throw 'T43_NATIVE_EXIT'}
 $k=[string]$Event.Kind
 if($k -cnotin @('Install','Recovery')){throw 'T43_KIND'}
 $img=if($k -ceq 'Install'){$c.Image}else{Join-Path $c.Root 'temp\winre.wim'}
 $target=Join-Path $c.Root 'M'
 $expected=if($k -ceq 'Install'){$s.InstallSHA}else{$s.RecoverySHA}
 function RequirePhase([string]$p){if($s.Phase -cne $p){throw 'T43_PHASE'}}
 function RequireActive {if($s.Kind -cne $k -or $Event.Attempt -cne $s.Attempt -or !$s.Attempt){throw 'T43_ATTEMPT'}}
 function Obs([string]$st,[bool]$hash){
  $o=$Event.Observation
  if($null -eq $o -or $o.Schema -cne 'BlueLite.OP42.NativeObservation.v1' -or $o.Root -cne $c.Root -or $o.Kind -cne $k -or $o.Image -cne $img -or $o.Target -cne $target -or $o.Index -ne 1 -or $o.State -cne $st -or $o.RuntimeAuthority -ne $false){throw 'T43_OBSERVATION'}
  $start=(Convert-BL43UTC $o.ObservedUTC);$end=(Convert-BL43UTC $o.CompletedUTC)
  if($start -lt (Convert-BL43UTC $State.LastUTC) -or $end -lt $start -or $end -gt $time){throw 'T43_OBSERVATION_TIME'}
  if($st -ceq 'Mounted'){
   if($o.TargetCount -ne 1 -or $o.Rows.Count -ne 1 -or $o.Rows[0].Path.TrimEnd([char]92) -ine $target -or $o.Rows[0].ImagePath -ine $img -or $o.Rows[0].Index -ne 1 -or $o.Rows[0].Status -ine 'Ok' -or $o.Rows[0].Mode -ine 'ReadWrite'){throw 'T43_MOUNTED_TUPLE'}
  }else{
   if($o.TargetCount -ne 0 -or $o.Metadata.Count -ne 1 -or ($st -ceq 'Baseline' -and $o.DirectoryEntries -ne 0)){throw 'T43_RELEASED_TUPLE'}
   if($k -ceq 'Install' -and ($o.Metadata[0].IndexCount -ne 1 -or $o.Metadata[0].Edition -ine 'Professional' -or $o.Metadata[0].Architecture -ne 9)){throw 'T43_INSTALL_PROFILE'}
   if($k -ceq 'Recovery' -and $o.Metadata[0].IndexCount -notin @(1,2)){throw 'T43_RECOVERY_PROFILE'}
  }
  if($hash){Assert-BL43SHA $o.ImageSHA}
  $o
 }
 function SetDigest($o){
  if($k -ceq 'Install'){$s.InstallSHA=$o.ImageSHA}else{$s.RecoverySHA=$o.ImageSHA;$s.RecoveryIndices=$o.Metadata[0].IndexCount}
 }
 function Idle {$s.Phase='Idle';$s.Kind='';$s.Attempt='';$s.Pending='';$s.AttemptCommits=0;$s.AttemptAppx=$false}
 switch -CaseSensitive ($Event.Action){
  'PreRecoveryExport' {
   RequirePhase 'Idle'
   if($k -cne 'Recovery' -or $s.RecoverySHA -or $Event.OutputAbsent -ne $true -or $Event.TargetCount -ne 0){throw 'T43_RECOVERY_EXPORT'}
   $s.Phase='RecoveryExport';$s.Kind=$k
  }
  'RecoveryExported' {
   RequirePhase 'RecoveryExport'
   if($k -cne 'Recovery' -or $s.Kind -cne $k){throw 'T43_RECOVERY_EXPORT'}
   $o=Obs 'Baseline' $true
   if($o.Metadata[0].IndexCount -ne 1){throw 'T43_RECOVERY_EXPORT'}
   SetDigest $o;Idle
  }
  'PreMount' {
   RequirePhase 'Idle';$o=Obs 'Baseline' $true
   if(!$expected -or $o.ImageSHA -cne $expected -or $Event.Attempt -cnotmatch '^[a-f0-9]{32}$' -or $Event.Attempt -eq ('0'*32) -or $Event.Attempt -cin $s.Attempts){throw 'T43_PREMOUNT'}
   $s.Attempts=@($s.Attempts)+@($Event.Attempt);$s.Attempt=$Event.Attempt;$s.Kind=$k;$s.Phase='Opening';$s.AttemptCommits=0;$s.AttemptAppx=$false
  }
  'Opened' {
   RequirePhase 'Opening';RequireActive;$null=Obs 'Mounted' $false;$s.Phase='Mounted'
  }
  'AppxChecked' {
   RequirePhase 'Mounted';RequireActive;$null=Obs 'Mounted' $false
   $v=$Event.AppxProof
   if($k -cne 'Install' -or $v.Status -cne 'PASS_EXACT_REQUIRED_PROVISIONED_IDENTITIES' -or $v.Build -cne $c.Build -or $v.UUID -cne $c.UUID -or $v.Required -lt 5){throw 'T43_APPX'}
   $s.AttemptAppx=$true
  }
  'PreCommit' {
   RequirePhase 'Mounted';RequireActive;$null=Obs 'Mounted' $false
   if($Event.Operation -cnotin @('Commit','Append') -or ($Event.Operation -ceq 'Append' -and $k -cne 'Recovery')){throw 'T43_COMMIT_MODE'}
   $s.Pending=$Event.Operation;$s.Phase='Committing'
  }
  'Committed' {
   RequirePhase 'Committing';RequireActive;$null=Obs 'Mounted' $false
   if($Event.Operation -cne $s.Pending){throw 'T43_COMMIT_MODE'}
   $s.AttemptCommits++
   if($k -ceq 'Install'){$s.InstallCommits++;if($s.AttemptAppx){$s.AppxCommitted=$true}}
   $s.Phase='Mounted';$s.Pending=''
  }
  'PreRelease' {
   RequirePhase 'Mounted';RequireActive;$null=Obs 'Mounted' $false
   if($Event.Operation -cnotin @('Discard','Commit')){throw 'T43_RELEASE_MODE'}
   $s.Pending=$Event.Operation;$s.Phase='Releasing'
  }
  'Released' {
   RequirePhase 'Releasing';RequireActive;$o=Obs 'Released' $true
   if($Event.Operation -cne $s.Pending){throw 'T43_RELEASE_MODE'}
   if($Event.Operation -ceq 'Discard' -and $s.AttemptCommits -eq 0 -and $o.ImageSHA -cne $expected){throw 'T43_DISCARD_CHANGED'}
   if($Event.Operation -ceq 'Commit' -and $k -ceq 'Install'){$s.InstallCommits++;if($s.AttemptAppx){$s.AppxCommitted=$true}}
   SetDigest $o;Idle
  }
  'PreTransform' {
   RequirePhase 'Idle';$o=Obs 'Released' $true
   if(!$expected -or $o.ImageSHA -cne $expected -or $Event.Operation -cnotin @('Optimize','Metadata','RecoverySplit') -or ($Event.Operation -ceq 'Metadata' -and $k -cne 'Install') -or ($Event.Operation -ceq 'RecoverySplit' -and ($k -cne 'Recovery' -or $s.RecoveryIndices -ne 2))){throw 'T43_TRANSFORM'}
   $s.Kind=$k;$s.Pending=$Event.Operation;$s.Phase='Transforming'
  }
  'Transformed' {
   RequirePhase 'Transforming';$o=Obs 'Released' $true
   if($s.Kind -cne $k -or $s.Pending -cne $Event.Operation){throw 'T43_TRANSFORM'}
   if($Event.Operation -ceq 'RecoverySplit'){Assert-BL43SHA $Event.AuxSHA;if($o.Metadata[0].IndexCount -ne 1){throw 'T43_RECOVERY_SPLIT'}}
   SetDigest $o;Idle
  }
  'Seal' {
   RequirePhase 'Idle';$o=Obs 'Released' $true
   if($k -cne 'Install' -or $o.ImageSHA -cne $s.InstallSHA -or !$s.AppxCommitted -or $s.InstallCommits -lt 1 -or !$s.RecoverySHA -or $Event.BootIndices -ne 2 -or $Event.BIOS -ne $true -or $Event.UEFI -ne $true -or $Event.Setup -ne $true){throw 'T43_SEAL'}
   Assert-BL43SHA $Event.BootSHA;$s.SetupSHA=$Event.BootSHA;$s.Sealed=$true;$s.Phase='Sealed'
  }
  default {throw 'T43_ACTION'}
 }
 $s
}
