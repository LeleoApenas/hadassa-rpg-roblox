# build_rbxlx.ps1
# Empacota todos os scripts Luau de src/ em HadassaRPG_Capitulo1.rbxlx (pronto para abrir no Roblox Studio!)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
$Src = Join-Path $Root "src"
$Out = Join-Path $Root "HadassaRPG_Capitulo1.rbxlx"

$script:RefCounter = 0
function Next-Ref {
    $script:RefCounter++
    return ("RBX{0:D6}" -f $script:RefCounter)
}

function Escape-CData([string]$text) {
    return $text.Replace("]]>", "]]]]><![CDATA[>")
}

function Build-DirScripts([string]$folderPath, [string]$indent) {
    $items = New-Object System.Collections.Generic.List[string]
    $files = Get-ChildItem -Path $folderPath -Filter "*.luau" -File | Sort-Object Name
    foreach ($file in $files) {
        $source = [System.IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)
        if ($file.Name.EndsWith(".server.luau")) {
            $cls = "Script"
            $name = $file.Name.Substring(0, $file.Name.Length - ".server.luau".Length)
        } elseif ($file.Name.EndsWith(".client.luau")) {
            $cls = "LocalScript"
            $name = $file.Name.Substring(0, $file.Name.Length - ".client.luau".Length)
        } else {
            $cls = "ModuleScript"
            $name = $file.Name.Substring(0, $file.Name.Length - ".luau".Length)
        }
        $ref = Next-Ref
        $safeName = [System.Security.SecurityElement]::Escape($name)
        $safeSrc = Escape-CData $source
        $xml = @"
$indent<Item class="$cls" referent="$ref">
$indent  <Properties>
$indent    <string name="Name">$safeName</string>
$indent    <ProtectedString name="Source"><![CDATA[$safeSrc]]></ProtectedString>
$indent  </Properties>
$indent</Item>
"@
        $items.Add($xml)
    }
    return ($items -join "`n")
}

$sharedItems = Build-DirScripts (Join-Path $Src "ReplicatedStorage\Shared") "        "
$serverItems = Build-DirScripts (Join-Path $Src "ServerScriptService") "      "
$clientItems = Build-DirScripts (Join-Path $Src "StarterPlayer\StarterPlayerScripts") "        "

$rbxlx = @"
<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External>
  <External>nil</External>
  <Item class="Workspace" referent="$(Next-Ref)">
    <Properties>
      <string name="Name">Workspace</string>
      <bool name="StreamingEnabled">false</bool>
    </Properties>
  </Item>
  <Item class="Players" referent="$(Next-Ref)">
    <Properties>
      <string name="Name">Players</string>
      <bool name="CharacterAutoLoads">false</bool>
    </Properties>
  </Item>
  <Item class="Lighting" referent="$(Next-Ref)">
    <Properties>
      <string name="Name">Lighting</string>
      <float name="Brightness">1.35</float>
      <float name="ClockTime">20.0</float>
      <float name="EnvironmentDiffuseScale">0.4</float>
      <float name="EnvironmentSpecularScale">0.55</float>
      <bool name="GlobalShadows">true</bool>
      <token name="Technology">4</token>
    </Properties>
  </Item>
  <Item class="MaterialService" referent="$(Next-Ref)">
    <Properties>
      <string name="Name">MaterialService</string>
      <bool name="Use2022MaterialsXml">true</bool>
    </Properties>
  </Item>
  <Item class="ReplicatedStorage" referent="$(Next-Ref)">
    <Properties>
      <string name="Name">ReplicatedStorage</string>
    </Properties>
    <Item class="Folder" referent="$(Next-Ref)">
      <Properties>
        <string name="Name">Shared</string>
      </Properties>
$sharedItems
    </Item>
  </Item>
  <Item class="ServerScriptService" referent="$(Next-Ref)">
    <Properties>
      <string name="Name">ServerScriptService</string>
    </Properties>
$serverItems
  </Item>
  <Item class="StarterPlayer" referent="$(Next-Ref)">
    <Properties>
      <string name="Name">StarterPlayer</string>
    </Properties>
    <Item class="StarterPlayerScripts" referent="$(Next-Ref)">
      <Properties>
        <string name="Name">StarterPlayerScripts</string>
      </Properties>
$clientItems
    </Item>
  </Item>
</roblox>
"@

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($Out, $rbxlx, $utf8NoBom)

# Valida o XML gerado
[xml]$doc = [System.IO.File]::ReadAllText($Out, $utf8NoBom)
$scriptNodes = $doc.SelectNodes("//Item[@class='Script' or @class='LocalScript' or @class='ModuleScript']")
Write-Host "Gerado com sucesso: $Out ($($scriptNodes.Count) scripts empacotados, XML valido!)"
