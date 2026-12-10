# Source-only/read-only AppX stage assertion for supported 26300.x amd64 Microsoft inbox topology.
# No mount, removal, provisioning, registry, native servicing or security setting operation.
Set-StrictMode -Version Latest
function Read-BLAppxIdentity([string]$Path,[bool]$Bundle) {
 $z=[IO.Compression.ZipFile]::OpenRead($Path)
 try {
  $name=if($Bundle){'AppxMetadata/AppxBundleManifest.xml'}else{'AppxManifest.xml'}
  $entries=@($z.Entries|Where-Object FullName -ieq $name)
  if($entries.Count -ne 1 -or $entries[0].Length -lt 1 -or $entries[0].Length -gt 4194304){throw 'APPX_MANIFEST_CARDINALITY_OR_SIZE'}
  $settings=[Xml.XmlReaderSettings]::new()
  $settings.DtdProcessing=[Xml.DtdProcessing]::Prohibit
  $settings.XmlResolver=$null
  $settings.MaxCharactersInDocument=4194304
  $s=$entries[0].Open()
  try {
   $reader=[Xml.XmlReader]::Create($s,$settings)
   try{$doc=[Xml.XmlDocument]::new();$doc.XmlResolver=$null;$doc.Load($reader)}finally{$reader.Dispose()}
  }finally{$s.Dispose()}
  $nodes=@($doc.DocumentElement.SelectNodes("*[local-name()='Identity']"))
  if($nodes.Count -ne 1){throw 'APPX_IDENTITY_CARDINALITY'}
  $id=$nodes[0];$n=$id.GetAttribute('Name');$v=$id.GetAttribute('Version');$pub=$id.GetAttribute('Publisher')
  if($n -notmatch '^[A-Za-z0-9.-]+$' -or $v -notmatch '^\d+\.\d+\.\d+\.\d+$' -or $pub -cne 'CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US'){throw 'APPX_UNSUPPORTED_IDENTITY_OR_PUBLISHER'}
  $null=[version]$v
  $arch=$id.GetAttribute('ProcessorArchitecture')
  $res=$id.GetAttribute('ResourceId')
  $fw=$doc.DocumentElement.SelectSingleNode("*[local-name()='Properties']/*[local-name()='Framework']")
  $isFramework=($null -ne $fw -and $fw.InnerText -ieq 'true')
  if($Bundle){$arch='neutral';$res='~'}elseif($arch -notin @('x64','neutral') -or $res){throw 'APPX_UNSUPPORTED_MAIN_ARCH_OR_RESOURCE'}
  $deps=@(foreach($d in $doc.DocumentElement.SelectNodes("*[local-name()='Dependencies']/*[local-name()='PackageDependency']")){
   $dn=$d.GetAttribute('Name');$dv=$d.GetAttribute('MinVersion');$dp=$d.GetAttribute('Publisher')
   if($dn -notmatch '^[A-Za-z0-9.-]+$' -or ($dp -and $dp -cne $pub) -or ($dv -and $dv -notmatch '^\d+\.\d+\.\d+\.\d+$')){throw 'APPX_UNSUPPORTED_DEPENDENCY'}
   [pscustomobject]@{Name=$dn;MinVersion=if($dv){$dv}else{'0.0.0.0'}}
  })
  $members=@(if($Bundle){foreach($m in $doc.DocumentElement.SelectNodes("*[local-name()='Packages']/*[local-name()='Package']")){
   $fn=$m.GetAttribute('FileName')
   $stubAttr=$m.GetAttribute('IsStub')
   if($stubAttr -and $stubAttr -notin 'true','false'){throw 'APPX_INVALID_STUB_FLAG'}
   $stub=$stubAttr -ieq 'true'
   if($stub){
    if($fn -notmatch '^AppxMetadata\\Stub\\[A-Za-z0-9_.-]+\.(appx|msix)$' -or $m.GetAttribute('Type') -ine 'application'){throw 'APPX_UNSAFE_STUB_MEMBER'}
   }elseif($fn -notmatch '^[A-Za-z0-9_.-]+\.(appx|msix)$'){throw 'APPX_UNSAFE_BUNDLE_MEMBER'}
   if($fn.Contains('..')){throw 'APPX_UNSAFE_BUNDLE_MEMBER'}
   [pscustomobject]@{File=$fn;Type=$m.GetAttribute('Type');Arch=$m.GetAttribute('Architecture');IsStub=$stub}
  }})
  [pscustomobject]@{Name=$n;Version=$v;Arch=$arch;ResourceId=$res;Publisher=$pub;Framework=$isFramework;Bundle=$Bundle;FullName=($n+'_'+$v+'_'+$arch+'_'+$res+'_8wekyb3d8bbwe');Dependencies=$deps;Members=$members}
 }finally{$z.Dispose()}
}
function Get-BLStageAppxPlan([string]$AppsRoot,[string]$ProjectedStage,[string]$G4Log,[string]$ResolvedUUP,[string]$RequiredAppsFile) {
 $a=[IO.Path]::GetFullPath($AppsRoot).TrimEnd([char]92)
 $p=[IO.Path]::GetFullPath($ProjectedStage).TrimEnd([char]92)
 if(![IO.Directory]::Exists($a) -or [IO.Path]::GetFileName($a) -ine 'Apps' -or [IO.Path]::GetFileName([IO.Path]::GetDirectoryName($a)) -ine 'UUPs'){throw 'APPX_SORT_ROOT'}
 if($p -notmatch '^[A-Za-z]:\\[A-Za-z0-9_.\\-]+$' -or $p.Length -gt 96){throw 'APPX_PROJECTED_STAGE_ROOT'}
 foreach($base in $a,$p){for($node=[IO.DirectoryInfo]::new($base);$node;$node=$node.Parent){if($node.Exists -and ($node.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'APPX_REPARSE'}}}
 $source=Get-Content -LiteralPath $ResolvedUUP -Raw|ConvertFrom-Json
 if($source.UUP_BUILD -notmatch '^26300\.\d+$' -or $source.UUP_ID -notmatch '^[0-9a-fA-F-]{36}$' -or $source.UUP_ARCH -ine 'amd64' -or $source.UUP_PACK -ine 'en-us' -or $source.UUP_EDITION -ine 'professional'){throw 'APPX_UNSUPPORTED_SOURCE_PROFILE'}
 $required=@(Get-Content -LiteralPath $RequiredAppsFile|ForEach-Object{$_.Trim()}|Where-Object{$_ -and !$_.StartsWith('#')})
 $expected=@('Microsoft.SecHealthUI','Microsoft.DesktopAppInstaller','Microsoft.WindowsCalculator','Microsoft.WindowsNotepad','Microsoft.Windows.Photos')
 if($required.Count -ne 5 -or @(Compare-Object @($required|Sort-Object) @($expected|Sort-Object) -CaseSensitive).Count){throw 'APPX_STAGING_CONTRACT'}
 $g=Get-Content -LiteralPath $G4Log -Raw
 if(@([regex]::Matches($g,'(?m)^Unresolved external/system dependencies: 0\r?$')).Count -ne 1){throw 'APPX_G4_UNRESOLVED_OR_MISSING'}
 $nodes=@(Get-ChildItem -LiteralPath $a -Recurse -Force)
 if(@($nodes|Where-Object{$_.Attributes -band [IO.FileAttributes]::ReparsePoint}).Count){throw 'APPX_SORTED_REPARSE'}
 $files=@($nodes|Where-Object{!$_.PSIsContainer})
 if(!$files.Count){throw 'APPX_EMPTY_SORTED_TREE'}
 $max=0
 $paths=@(foreach($f in $files){
  $rel='UUPs\Apps\'+[IO.Path]::GetRelativePath($a,$f.FullName)
  $target=Join-Path $p $rel
  if($target.Length -gt 220){throw 'APPX_PROJECTED_PATH_BUDGET_220'}
  if($target.Length -gt $max){$max=$target.Length}
  [pscustomobject]@{Relative=$rel;ActualLength=$f.FullName.Length;ProjectedLength=$target.Length;SHA256=(Get-FileHash -LiteralPath $f.FullName).Hash;Bytes=$f.Length}
 })
 $rows=[Collections.Generic.List[object]]::new()
 $dependencies=[Collections.Generic.List[object]]::new()
 foreach($n in $required){
  $dir=Join-Path $a ($n+'_8wekyb3d8bbwe')
  if(![IO.Directory]::Exists($dir) -or ![IO.File]::Exists((Join-Path $dir 'License.xml'))){throw "APPX_REQUIRED_LICENSE_OR_FOLDER $n"}
  $packages=@(Get-ChildItem -LiteralPath $dir -File|Where-Object Extension -in '.appx','.msix','.appxbundle','.msixbundle')
  $bundles=@($packages|Where-Object Extension -in '.appxbundle','.msixbundle')
  if($bundles.Count -eq 1){$main=$bundles[0];$bundle=$true}
  elseif($bundles.Count -eq 0 -and $packages.Count -eq 1){$main=$packages[0];$bundle=$false}
  else{throw "APPX_MAIN_CARDINALITY $n"}
  $id=Read-BLAppxIdentity $main.FullName $bundle
  if($id.Name -cne $n -or $id.Framework){throw "APPX_MAIN_IDENTITY $n"}
  $rows.Add($id)
  foreach($dep in $id.Dependencies){$dependencies.Add($dep)}
  if($bundle){
   foreach($stub in @($id.Members|Where-Object{$_.IsStub -and $_.Arch -in 'x64','neutral'})){
    if(![IO.File]::Exists((Join-Path $dir $stub.File))){throw "APPX_DECLARED_STUB_NOT_SORTED $n"}
   }
   $members=@($id.Members|Where-Object{$_.Type -ieq 'application' -and $_.Arch -in 'x64','neutral' -and !$_.IsStub})
   if($members.Count -ne 1){throw "APPX_BUNDLE_APPLICATION_CARDINALITY $n"}
   $child=Join-Path $dir $members[0].File
   if(![IO.File]::Exists($child)){throw "APPX_BUNDLE_CHILD_NOT_SEPARATELY_SORTED $n"}
   $ci=Read-BLAppxIdentity $child $false
   if($ci.Name -cne $n -or $ci.Framework){throw "APPX_CHILD_IDENTITY $n"}
   foreach($dep in $ci.Dependencies){$dependencies.Add($dep)}
  }
 }
 $fwDir=Join-Path $a 'MSIXFramework'
 $providers=@(if([IO.Directory]::Exists($fwDir)){Get-ChildItem -LiteralPath $fwDir -File|Where-Object Extension -in '.appx','.msix'})
 $map=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($f in $providers){
  $id=Read-BLAppxIdentity $f.FullName $false
  if(!$id.Framework -or !$map.TryAdd($id.Name,$id)){throw 'APPX_PROVIDER_DUPLICATE_OR_NOT_FRAMEWORK'}
  $rows.Add($id)
  foreach($dep in $id.Dependencies){$dependencies.Add($dep)}
 }
 foreach($dep in $dependencies){if(!$map.ContainsKey($dep.Name) -or [version]$map[$dep.Name].Version -lt [version]$dep.MinVersion){throw "APPX_PROVIDER_MISSING_OR_VERSION $($dep.Name)"}}
 # The physical sorted providers are dynamically retained even if a provider is not directly referenced.
 $names=@($rows.ToArray()|ForEach-Object FullName)
 if(@($names|Sort-Object -Unique).Count -ne $names.Count){throw 'APPX_EXPECTED_DUPLICATE'}
 [pscustomobject]@{Schema='BlueLite.AppxStageGate.Plan.v1';Build=$source.UUP_BUILD;UUID=$source.UUP_ID;SourceSHA256=(Get-FileHash -LiteralPath $ResolvedUUP).Hash;G4SHA256=(Get-FileHash -LiteralPath $G4Log).Hash;RequiredSHA256=(Get-FileHash -LiteralPath $RequiredAppsFile).Hash;AppsRoot=$a;ProjectedStage=$p;MaxProjectedPath=$max;Files=$paths;Expected=$rows.ToArray();DependencyRows=$dependencies.ToArray()}
}
function Assert-BLStageAppxInventory([object]$Plan,[object[]]$Inventory) {
 if($Plan.Schema -cne 'BlueLite.AppxStageGate.Plan.v1' -or @($Plan.Expected).Count -lt 5 -or @($Inventory).Count -eq 0){throw 'APPX_INVENTORY_OR_PLAN_EMPTY'}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($item in $Inventory){if([string]::IsNullOrWhiteSpace([string]$item.PackageName) -or !$seen.Add([string]$item.PackageName)){throw 'APPX_INVENTORY_DUPLICATE_OR_EMPTY'}}
 $verified=@(foreach($e in $Plan.Expected){
  $m=@($Inventory|Where-Object{$_.PackageName -ieq $e.FullName})
  if($m.Count -ne 1 -or $m[0].DisplayName -cne $e.Name -or [string]$m[0].Version -cne $e.Version -or [string]$m[0].ResourceId -cne $e.ResourceId){throw "APPX_REQUIRED_PROVISIONED_IDENTITY $($e.FullName)"}
  [pscustomobject]@{Identity=$e.Name;FullName=$e.FullName;Status='PRESENT_EXACT'}
 })
 [pscustomobject]@{Status='PASS_EXACT_REQUIRED_PROVISIONED_IDENTITIES';Build=$Plan.Build;UUID=$Plan.UUID;Required=$verified.Count;InventoryCount=@($Inventory).Count;Rows=$verified}
}
