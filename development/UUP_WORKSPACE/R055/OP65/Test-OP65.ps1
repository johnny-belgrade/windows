#requires -Version 7.5
param([string]$SourceFile,[string]$Patch)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if((Get-FileHash -LiteralPath $SourceFile).Hash -ne '10089D4CEE4A8E74AC4EB441AB97D8C197193FE360B6E0901E34A54CFF74E2A2'){throw 'source'}
$tok=$null;$err=$null
$root=[management.automation.language.parser]::ParseFile($SourceFile,[ref]$tok,[ref]$err)
$fn=@($root.FindAll({param($a)$a -is [Management.Automation.Language.FunctionDefinitionAst] -and $a.Name -in 'Convert-BL42HiveAlias','Convert-RegDword'},$true))
if($fn.Count -ne 2 -or $err.Count){throw 'functions'}
foreach($f in $fn){
 if($f.Body.FindAll({param($a)$a -is [Management.Automation.Language.CommandAst]},$true).Count){throw 'unexpected command'}
 . ([scriptblock]::Create($f.Extent.Text))
}
if((Get-FileHash -LiteralPath $Patch).Hash -ne '4429A66A0FC4777C7EF072D8B584C8EFD5FFC9D5B7F0DEA061E1A58F75846C85'){throw 'patch hash'}
$lines=[io.file]::ReadAllLines($Patch)
$htext=($lines[3..($lines.Count-1)]|Where-Object {$_.StartsWith('+')}|ForEach-Object {$_.Substring(1)}) -join [char]10
$hast=[management.automation.language.parser]::ParseInput($htext,[ref]$tok,[ref]$err)
if($err.Count){throw 'parse'}
foreach($node in $hast.FindAll({param($a)$a -is [Management.Automation.Language.CommandAst]},$true)){
 if($node.GetCommandName() -notin 'Get-RegRawValue','Convert-RegDword','Convert-BL42HiveAlias','Invoke-Reg','Out-Null'){throw 'unsupported call'}
}
$scriptBody=$hast.GetScriptBlock()
function Get-RegRawValue([string]$Key,[string]$Name){
 $k=Convert-BL42HiveAlias $Key
 $mock.Reads++
 if($k -ceq "HKLM\$expectedName\Select" -and $Name -ceq 'Default'){return $mock.Default}
 if($k -cne $expectedKey -or $Name -cne 'Start'){throw 'WRONG_READ'}
 if($mock.Reads -eq 3 -and $mock.Drop){return $null}
 return $mock.Start
}
function Invoke-Reg([string[]]$RegArgs,[string]$Label){
 $mapped=@($RegArgs | ForEach-Object {Convert-BL42HiveAlias $_})
 $allowed=@('add',$expectedKey,'/v','Start','/t','REG_DWORD','/d','4','/f')
 if(($mapped -join '|') -cne ($allowed -join '|')){throw 'WRONG_TARGET'}
 $mock.Writes++
 if($mock.Reject){throw 'IO_DENIED'}
 if(!$mock.NoEffect){$mock.Start='0x4'}
 return 0
}
$matrix=@(
 @('automatic','OK',1),@('manual','OK',1),@('already','OK',0),@('disabledFlag','OK',0),
 @('unsupported','OP65_SEARCH_BUILD',0),@('wrongAlias','OP65_SEARCH_OWNER',0),
 @('selectors','OP65_SEARCH_SELECT',0),@('missingDefault','OP65_SEARCH_SELECT',0),
 @('badControl','OP65_SEARCH_SELECT',0),@('absent','OP65_SEARCH_PRE',0),
 @('bootDriver','OP65_SEARCH_PRE',0),@('badFlag','OP65_SEARCH_FLAG',0),
 @('writeDenied','IO_DENIED',1),@('stale','OP65_SEARCH_POST',1),
 @('lostReadback','OP65_SEARCH_POST',1),@('secondSet','OK',1)
)
foreach($case in $matrix){
 $id=$case[0]
 $mock=@{Reads=0;Writes=0;Default='0x1';Start='0x2';Drop=$false;Reject=$false;NoEffect=$false}
 $actualBuild='26300.10253';$disableSearch=1;$controlSet='ControlSet001';$cur=1
 $BL42Parent=@{RunId=('a'*32)};$BL42Attempt='b'*32
 $expectedName='BL42_'+('a'*32)+'_'+('b'*32)+'_SYSTEM'
 $BL42SysName=$expectedName;$BL42SoftName='fixtureSoftware'
 $actions=[collections.generic.list[string]]::new()
 switch($id){
 'manual' {$mock.Start='3'}
 'already' {$mock.Start='0x4'}
 'disabledFlag' {$disableSearch=0}
 'unsupported' {$actualBuild='26300.10248'}
 'wrongAlias' {$BL42SysName='BlueLiteSYSTEM'}
 'selectors' {$mock.Default='0x2'}
 'missingDefault' {$mock.Default=$null}
 'badControl' {$controlSet='ControlSet002'}
 'absent' {$mock.Start=$null}
 'bootDriver' {$mock.Start='0x0'}
 'badFlag' {$disableSearch=2}
 'writeDenied' {$mock.Reject=$true}
 'stale' {$mock.NoEffect=$true}
 'lostReadback' {$mock.Drop=$true}
 'secondSet' {$cur=2;$controlSet='ControlSet002';$mock.Default='0x2'}
 }
 $expectedKey="HKLM\$expectedName\$controlSet\Services\WSearch"
 $status='OK'
 try{& $scriptBody}catch{$status=$_.Exception.Message}
 $pass=($status -ceq $case[1] -and $mock.Writes -eq $case[2])
 if($id -eq 'disabledFlag'){$pass=$pass -and $mock.Reads -eq 0}
 elseif($status -eq 'OK'){$pass=$pass -and $mock.Start -eq '0x4' -and $mock.Reads -eq 3 -and $actions.Count -eq 2}
 [pscustomobject]@{Case=$id;Status=$status;Reads=$mock.Reads;Writes=$mock.Writes;Pass=[bool]$pass}
}
