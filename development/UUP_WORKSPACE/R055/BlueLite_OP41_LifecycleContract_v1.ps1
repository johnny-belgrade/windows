# Pure PS7 contract. Supplied observations are NOT native proof. No image or host operation.
Set-StrictMode -Version Latest
function Test-BL41Lifecycle {
 [CmdletBinding()]param(
  [Parameter(Mandatory)][object]$Context,
  [Parameter(Mandatory)][object[]]$Events,
  [Parameter(Mandatory)][ValidateRange(1,86400)][int]$MaxGapSeconds
 )
 $ErrorActionPreference='Stop'
 $root=[IO.Path]::GetFullPath([string]$Context.Root).TrimEnd([char]92)
 if($root -cne $Context.Root -or $root.Length -gt 96 -or $root -notmatch '^C:\\work\\[A-Za-z0-9_.\\-]+$'){throw 'L41_ROOT'}
 if($Context.RunId -cnotmatch '^[0-9a-f]{32}$' -or $Context.Nonce -cnotmatch '^[0-9A-F]{32}$' -or $Context.RunId -eq ('0'*32) -or $Context.Nonce -eq ('0'*32)){throw 'L41_RUN'}
 foreach($h in @($Context.ParentSHA,$Context.SortedSHA)){if($h -cnotmatch '^[A-F0-9]{64}$' -or $h -eq ('0'*64)){throw 'L41_SOURCE'}}
 $profile=@{
  Install=@{Image='ISOFOLDER\sources\install.wim';Target='M';Indices=@(1)}
  Recovery=@{Image='temp\winre.wim';Target='M';Indices=@(1)}
  Setup=@{Image='ISOFOLDER\sources\boot.wim';Target='M';Indices=@(1,2)}
  Final=@{Image='ISOFOLDER\sources\install.wim';Target='F\M';Indices=@(1)}
 }
 $states=@{}
 $active=''
 $sequence=0;$lastId='';$lastTime=[datetimeoffset]::Parse([string]$Context.StartUTC)
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
 $failure=$null;$finish=$false
 function Sha([string]$v){if($v -cnotmatch '^[A-F0-9]{64}$' -or $v -eq ('0'*64)){throw 'L41_IMAGE_SHA'}}
 foreach($e in $Events){
  if($finish -or $null -ne $failure){throw 'L41_TERMINAL'}
  $sequence++
  if($e.RunId -cne $Context.RunId -or $e.Nonce -cne $Context.Nonce -or $e.ParentSHA -cne $Context.ParentSHA -or $e.SortedSHA -cne $Context.SortedSHA -or $e.Sequence -ne $sequence -or $e.PreviousId -cne $lastId -or $e.EventId -cnotmatch '^[0-9a-f]{32}$' -or !$seen.Add([string]$e.EventId)){throw 'L41_EVENT_BINDING'}
  $t=[datetimeoffset]::Parse([string]$e.UTC)
  if($t -lt $lastTime -or ($t-$lastTime).TotalSeconds -gt $MaxGapSeconds){throw 'L41_EVENT_TIME'}
  $lastId=[string]$e.EventId;$lastTime=$t
  if($e.Action -ceq 'Failure'){
   if([int]$e.ExitCode -eq 0 -or [string]::IsNullOrWhiteSpace([string]$e.Error)){throw 'L41_FAILURE'}
   $failure=[pscustomobject]@{Code=[int]$e.ExitCode;Error=[string]$e.Error;Active=$active}
   continue
  }
  if([int]$e.ExitCode -ne 0){throw 'L41_UNRECORDED_FAILURE'}
  if($e.Action -ceq 'Finish'){
   if($active -ne '' -or !$states.ContainsKey('Install:1') -or !$states.ContainsKey('Final:1')){throw 'L41_FINISH_STATE'}
   foreach($s in $states.Values){if($s.Phase -cne 'Released' -or !$s.Committed){throw 'L41_FINISH_STATE'}}
   if($e.ImageSHA -cne $states['Final:1'].SHA -or $e.BootIndices -ne 2 -or $e.BIOS -ne $true -or $e.UEFI -ne $true -or $e.InstalledWinRE -ne $false){throw 'L41_FINISH_MEDIA'}
   Sha $e.BootSHA
   $finish=$true;continue
  }
  $kind=[string]$e.Kind
  if(!$profile.ContainsKey($kind) -or $kind -cnotin @('Install','Recovery','Setup','Final')){throw 'L41_KIND'}
  $p=$profile[$kind];$index=[int]$e.Index
  $image=Join-Path $root $p.Image;$target=Join-Path $root $p.Target
  if($index -notin $p.Indices -or $e.Image -cne $image -or $e.Target -cne $target){throw 'L41_TARGET'}
  $key="$($kind):$index"
  if($kind -ceq 'Final' -and (!$states.ContainsKey('Install:1') -or $states['Install:1'].Phase -cne 'Released' -or !$states['Install:1'].Committed)){throw 'L41_FINAL_ORDER'}
  $s=$states[$key]
  switch -CaseSensitive ($e.Action){
   'Produced' {
    if($null -ne $s -or $active -ne '' -or $e.TargetCount -ne 0 -or $e.ProducerExit -ne 0 -or $e.ProducerSHA -cnotmatch '^[A-F0-9]{64}$'){throw 'L41_PRODUCED'}
    Sha $e.ImageSHA
    if($kind -ceq 'Final' -and $e.ImageSHA -cne $states['Install:1'].SHA){throw 'L41_FINAL_INPUT'}
    $states[$key]=@{Phase='Produced';SHA=[string]$e.ImageSHA;Attempt='';Committed=$false}
   }
   'Preflight' {
    if($null -eq $s -or $s.Phase -cnotin @('Produced','Released') -or $active -ne '' -or $e.TargetCount -ne 0 -or $e.DirectoryEntries -ne 0 -or $e.ImageSHA -cne $s.SHA -or $e.Attempt -cnotmatch '^[0-9a-f]{32}$' -or $e.Attempt -ceq $s.Attempt){throw 'L41_PREFLIGHT'}
    $s.Attempt=[string]$e.Attempt;$s.Phase='Preflight';$s.Committed=$false;$active=$key
   }
   'Mounted' {
    if($null -eq $s -or $active -cne $key -or $s.Phase -cne 'Preflight' -or $e.Attempt -cne $s.Attempt -or $e.TargetCount -ne 1 -or $e.MountStatus -cne 'Ok' -or $e.MountMode -cne 'ReadWrite'){throw 'L41_MOUNTED'}
    $s.Phase='Mounted'
   }
   'Commit' {
    if($null -eq $s -or $active -cne $key -or $s.Phase -cne 'Mounted' -or $e.Attempt -cne $s.Attempt -or $e.TargetCount -ne 1 -or $e.MountStatus -cne 'Ok' -or $e.MountMode -cne 'ReadWrite'){throw 'L41_COMMIT'}
    $s.Committed=$true
   }
   'Released' {
    if($null -eq $s -or $active -cne $key -or $s.Phase -cne 'Mounted' -or $e.Attempt -cne $s.Attempt -or $e.TargetCount -ne 0 -or $e.ReleaseMode -cnotin @('Commit','Discard')){throw 'L41_RELEASE'}
    Sha $e.ImageSHA
    if($e.ReleaseMode -ceq 'Commit'){$s.Committed=$true}
    if(!$s.Committed -and $e.ImageSHA -cne $s.SHA){throw 'L41_DISCARD_CHANGED'}
    $s.SHA=[string]$e.ImageSHA;$s.Phase='Released';$active=''
   }
   default {throw 'L41_ACTION'}
  }
 }
 if($null -ne $failure){return [pscustomobject]@{Status='HOLD_MODEL_FAILURE';Failure=$failure;Events=$sequence;RuntimeAuthority=$false}}
 if(!$finish){throw 'L41_INCOMPLETE'}
 [pscustomobject]@{Status='PASS_LIFECYCLE_MODEL_ONLY';Events=$sequence;Targets=$states.Count;RuntimeAuthority=$false}
}
