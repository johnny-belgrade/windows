#requires -Version 7.5
# OP68. No native registry, DISM, image or guest operations.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$SourceFile,
 [Parameter(Mandatory)][string]$Candidate,
 [Parameter(Mandatory)][string]$ProfilePath,
 [ValidateSet('Profile','Failure','Parity','All')][string]$Suite='All',
 [switch]$Reverse
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Test-Pin([string]$Path,[string]$SHA){
 $f=Get-Item -LiteralPath $Path -Force
 if($f.PSIsContainer -or ($f.Attributes -band [io.fileattributes]::ReparsePoint) -or
    (Get-FileHash -LiteralPath $f.FullName).Hash -cne $SHA){ throw "Unverified input: $Path" }
}
Test-Pin $SourceFile '10089D4CEE4A8E74AC4EB441AB97D8C197193FE360B6E0901E34A54CFF74E2A2'
Test-Pin $Candidate '6EC271BF19E00F4AC2C6F79CFE3C0FED4C4A8CFADB66B4BE77FB3A8F33389261'
Test-Pin $ProfilePath '38FAE89475A32A77533C7996A2AFCBCA8AD53D9C08FD08CF7AE62FB5BC787F55'
$realLines=[IO.File]::ReadAllLines($ProfilePath)

function Get-Policy([string]$Path,[bool]$Changed){
 $t=$null; $e=$null
 $ast=[Management.Automation.Language.Parser]::ParseFile($Path,[ref]$t,[ref]$e)
 if($e.Count){throw 'Full source syntax'}
 $l=[IO.File]::ReadAllLines($Path)
 $names='Read-SimpleIni','Get-IniInt','Convert-BL42HiveAlias','Invoke-Reg','Get-RegRawValue','Convert-RegDword','Assert-BlueLiteWimIdentity'
 $defs=@($ast.FindAll({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in $names},$true))
 if($defs.Count -ne 7){throw 'Helper inventory'}
 $early=8*[int]$Changed; $mid=12*[int]$Changed; $late=39*[int]$Changed
 $parts=@(
   ($defs.Extent.Text -join [char]10)
   ($l[(251+$early)..(264+$mid)] -join [char]10)
   ($l[(365+$mid)..(381+$mid)] -join [char]10)
   ($l[(431+$mid)..(457+$late)] -join [char]10)
 )
 $code=$parts -join [char]10
 if(([regex]::Matches($code,'& reg\.exe ')).Count -ne 4){throw 'Native site count'}
 $safe=$code.Replace('& reg.exe ','Invoke-OP68Fixture ')
 $tree=[Management.Automation.Language.Parser]::ParseInput($safe,[ref]$t,[ref]$e)
 if($e.Count){throw 'Extracted syntax'}
 $allow=$names+@('Test-Path','Get-Content','ForEach-Object','Where-Object','Out-Null','Compare-Object','ConvertFrom-Json','Start-Sleep','Select-Object','Invoke-OP68Fixture')
 foreach($cmd in $tree.FindAll({param($n) $n -is [Management.Automation.Language.CommandAst]},$true)){
   if(!$cmd.GetCommandName() -or $cmd.GetCommandName() -notin $allow){throw "Unexpected command $($cmd.Extent.Text)"}
 }
 $tree.GetScriptBlock()
}
$baseline=Get-Policy $SourceFile $false
$proposal=Get-Policy $Candidate $true
function Invoke-OP68Fixture {
 $a=@($args)
 $op=$a[0];$k=$a[1]
 Set-Variable -Scope 1 -Name LASTEXITCODE -Value 0
 if($op -in 'load','unload'){
   if($k -cne "HKLM\$BL42SysName"){throw 'fixture: mount name'}
   if($op -eq 'load'){$track.Loads++}else{$track.Unloads++}
   return
 }
 if($op -eq 'add'){
   if($a.Count -ne 9 -or ($a[2..6] -join '|') -cne '/v|Start|/t|REG_DWORD|/d' -or $a[8] -cne '/f'){throw 'fixture: unexpected write'}
   if($k -ceq $searchKey){
     if($a[7] -cne '4'){throw 'fixture: not 4'}
     $track.Writes++
     if($Fault -eq 'denied'){Set-Variable -Scope 1 -Name LASTEXITCODE -Value 5;return}
     if($Fault -ne 'stale'){$track.Start=4}
     return
   }
   if($k -notlike "HKLM\$BL42SysName\$set\Services\*" -or $k -match 'WSearch'){throw 'fixture: foreign write'}
   $track.Others.Add("write:$k=$($a[7])")
   return
 }
 if($op -ne 'query'){throw 'fixture: operation'}
 if($a.Count -eq 2){
   if(!$k.StartsWith("HKLM\BlueLiteSYSTEM\$set\Services\")){throw 'fixture: existence path'}
   $svc=$k.Split('\')[-1]
   if($svc -eq 'WSearch'){$track.Legacy++}else{$track.Others.Add("query:$k")}
   if(!$ForceLoop){Set-Variable -Scope 1 -Name LASTEXITCODE -Value 1}
   return
 }
 if($a.Count -ne 4 -or $a[2] -ne '/v'){throw 'fixture: read'}
 $name=$a[3];$type='REG_DWORD'
 if($k -ceq "HKLM\$BL42SoftName\Microsoft\Windows NT\CurrentVersion"){
   if($name -eq 'CurrentBuildNumber'){$type='REG_SZ';$value=$family}
   elseif($name -eq 'UBR'){$value=$revision}
   else{throw 'fixture: build'}
 }elseif($k -ceq "HKLM\$BL42SysName\Select"){
   $value=$number
   if($name -eq 'Default'){
     if($Fault -eq 'different'){$value=2}
     if($Fault -eq 'noDefault'){Set-Variable -Scope 1 -Name LASTEXITCODE -Value 1;return}
     if($Fault -eq 'badSelectType'){$type='REG_SZ'}
   }elseif($name -eq 'Current'){
     $track.CurrentReads++
     if($Fault -eq 'drift' -and $track.CurrentReads -gt 1){$value=2}
     if($Fault -eq 'noCurrent'){Set-Variable -Scope 1 -Name LASTEXITCODE -Value 1;return}
   }else{throw 'fixture: selector'}
 }elseif($k -ceq $searchKey -and $name -ceq 'Start'){
   $track.Reads++
   if($Fault -eq 'missing' -or ($Fault -eq 'lost' -and $track.Reads -gt 1)){
      Set-Variable -Scope 1 -Name LASTEXITCODE -Value 1;return
   }
   if($Fault -eq 'badType' -or ($Fault -eq 'postType' -and $track.Reads -gt 1)){$type='REG_SZ'}
   if($Fault -eq 'duplicate'){"    Start    REG_DWORD    0x3"}
   $value=$track.Start
 }else{throw "fixture: query $k $name"}
 if($type -eq 'REG_DWORD' -and $Fault -ne 'decimal'){$value='0x{0:x}' -f [long]$value}
 "    $name    $type    $value"
}
function Invoke-Case([scriptblock]$Policy,[string]$Fault='normal',[int]$Rev=10253,[int]$Initial=2,
 [string]$Flag='shipped',[int]$SysMain=1,[int]$DoStart=3,[bool]$ForceLoop=$false){
 $iniLines=@(foreach($l in $realLines){
   if($l -like 'DisableSearchIndexing=*'){
     if($Flag -eq 'omit'){continue}
     if($Flag -ne 'shipped'){"DisableSearchIndexing=$Flag";continue}
   }
   if($l -like 'DisableSysMain=*'){"DisableSysMain=$SysMain";continue}
   if($l -like 'DeliveryOptimizationStart=*'){"DeliveryOptimizationStart=$DoStart";continue}
   $l
 })
 # Supply only profile data to the exact INI reader. No fixture ever reaches the host.
 function Get-Content([string]$LiteralPath,[switch]$Raw){
   if($LiteralPath -cne $ProfilePath -or $Raw){throw 'fixture: profile path'}
   $iniLines
 }
 $family=if($Fault -eq 'family'){'26200'}else{'26300'}
 $revision=if($Fault -eq 'zeroBuild'){0}else{$Rev}
 $number=if($Fault -eq 'second'){2}elseif($Fault -eq 'zeroSet'){0}else{1}
 $set='ControlSet{0:D3}' -f $number
 $buildId=if($Fault -eq 'mismatch'){'26300.9999'}else{"$family.$revision"}
 $baselineWimIdentity=[pscustomobject]@{Index=1;Build=$buildId;Version="10.0.$buildId";Architecture=9;SPBuild=$revision;Edition='Professional';Languages=@('en-us')}
 $BL42Parent=@{RunId=('a'*32)}
 $BL42Attempt='b'*32
 $BL42SoftName="BL42_$($BL42Parent.RunId)_$($BL42Attempt)_SOFTWARE"
 $BL42SysName="BL42_$($BL42Parent.RunId)_$($BL42Attempt)_SYSTEM"
 $searchKey="HKLM\$BL42SysName\$set\Services\WSearch"
 if($Fault -eq 'owner'){$BL42SysName='BL42_wrong_SYSTEM'}
 $sysHive='PRIVATE-FIXTURE'
 $ExpectedBuildFile=$null
 $actions=[collections.generic.list[string]]::new()
 $track=@{Loads=0;Unloads=0;Reads=0;CurrentReads=0;Writes=0;Start=$Initial;Legacy=0;Others=[collections.generic.list[string]]::new()}
 $failure='OK'
 try{. $Policy}catch{$failure=$_.Exception.Message}
 if($failure -like 'fixture:*'){throw $failure}
 if($track.Loads -ne $track.Unloads){throw "unbalanced lifecycle $Fault"}
 [pscustomobject]@{Status=$failure;Start=$track.Start;Writes=$track.Writes;Reads=$track.Reads;Legacy=$track.Legacy;
   Loads=$track.Loads;Unloads=$track.Unloads;Log=@($actions|Where-Object {$_ -match 'WSearch'});Others=$track.Others.ToArray()}
}
$rows=[collections.generic.list[object]]::new()
function Add-Result($Group,$Id,$r){
 $rows.Add([pscustomobject]@{Group=$Group;Id=$Id;Outcome=$r.Status;Start=$r.Start;Reads=$r.Reads;Writes=$r.Writes;
     Loads=$r.Loads;Unloads=$r.Unloads;OtherCalls=$r.Others.Count})
}
if($Suite -in 'Profile','All'){
 $profiles=@(
   @('10075','normal',10075,2,'shipped',1),@('10248','normal',10248,2,'shipped',1),
   @('10253','normal',10253,2,'shipped',1),@('off','normal',10253,2,'0',0),
   @('default','normal',10253,2,'omit',1),@('manual','normal',10253,3,'1',1),
   @('already','normal',10253,4,'1',0),@('alternateSet','second',10253,2,'1',1),
   @('decimal','decimal',10253,2,'1',1),@('syntheticUBR','normal',12345,2,'1',1),
   @('offMissing','missing',10253,3,'0',0)
 )
 if($Reverse){[array]::Reverse($profiles)}
 foreach($v in $profiles){
   $r=Invoke-Case -Policy $proposal -Fault $v[1] -Rev $v[2] -Initial $v[3] -Flag $v[4]
   $active=$v[4] -ne '0'
   $target=if($active){4}else{$v[3]}
   if($r.Status -ne 'OK' -or $r.Legacy -or $r.Loads -ne 1 -or $r.Writes -ne $v[5] -or $r.Start -ne $target -or
       $r.Reads -ne (2*[int]$active) -or $r.Log.Count -ne (2*[int]$active) -or
       ($active -and $r.Log[-1] -notmatch 'Start readback=4$')){throw "profile $($v[0]): $($r|ConvertTo-Json -Compress)"}
   Add-Result 'Profile' $v[0] $r
 }
}
if($Suite -in 'Failure','All'){
 $bad=@(
   @('family','REFUSED: image family *',0,0),@('mismatch','WIM_IDENTITY_EXPECTED_BUILD_MISMATCH',0,0),
   @('zeroBuild','WSEARCH_BUILD_MISMATCH',0,1),@('owner','WSEARCH_OWNER_MISMATCH',0,1),
   @('noCurrent','Could not read offline SYSTEM Select\Current.',0,1),
   @('different','WSEARCH_SELECT_MISMATCH',0,1),@('noDefault','WSEARCH_SELECT_MISMATCH',0,1),
   @('badSelectType','WSEARCH_SELECT_MISMATCH',0,1),@('zeroSet','WSEARCH_SELECT_MISMATCH',0,1),
   @('drift','WSEARCH_SELECT_MISMATCH',0,1),@('missing','WSEARCH_START_INVALID',0,1),
   @('badType','WSEARCH_START_INVALID',0,1),@('duplicate','WSEARCH_START_INVALID',0,1),
   @('driver','WSEARCH_START_INVALID',0,1),@('denied','Set offline WSearch Start failed with reg.exe exit code 5',1,1),
   @('stale','WSEARCH_READBACK_FAILED',1,1),@('lost','WSEARCH_READBACK_FAILED',1,1),
   @('postType','WSEARCH_READBACK_FAILED',1,1),@('badFlag','WSEARCH_PROFILE_INVALID',0,0),
   @('emptyFlag','WSEARCH_PROFILE_INVALID',0,0),@('textFlag','WSEARCH_PROFILE_INVALID',0,0)
 )
 if($Reverse){[array]::Reverse($bad)}
 foreach($v in $bad){
   $initial=if($v[0] -eq 'driver'){1}else{2}
   $flag=switch($v[0]){'badFlag'{'2'}'emptyFlag'{''}'textFlag'{'yes'}default{'1'}}
   $r=Invoke-Case -Policy $proposal -Fault $v[0] -Initial $initial -Flag $flag
   if($r.Status -notlike $v[1] -or $r.Writes -ne $v[2] -or $r.Loads -ne $v[3] -or $r.Legacy -or
     $r.Others.Count -or ($r.Log -match 'readback=')){throw "failure $($v[0]): $($r|ConvertTo-Json -Compress)"}
   Add-Result 'Failure' $v[0] $r
 }
}
if($Suite -in 'Parity','All'){
 $flags=@('0','1')
 if($Reverse){[array]::Reverse($flags)}
 foreach($flag in $flags){foreach($sys in 0,1){foreach($doValue in 2,3){foreach($exists in $false,$true){
   $id="Search=$flag SysMain=$sys DoSvc=$doValue Present=$exists"
   $opt=@{Flag=$flag;SysMain=$sys;DoStart=$doValue;ForceLoop=$exists}
   $before=Invoke-Case -Policy $baseline @opt
   $after=Invoke-Case -Policy $proposal @opt
   if($after.Status -ne 'OK' -or $before.Status -ne 'OK' -or $after.Legacy -or $before.Legacy -ne [int]$flag -or
      $after.Writes -ne [int]$flag -or $after.Others.Count -ne (8+$sys)*(1+[int]$exists) -or
      ($after.Others -join '|') -cne ($before.Others -join '|') -or
      ($after.Others -match '\\(wuauserv|WinDefend|BITS|TrustedInstaller)(=|$)')){throw "parity $id $($after.Status) $($before.Status)"}
   Add-Result 'Parity' $id $after
 }}}}
}
$rows.ToArray() | Sort-Object Group,Id
