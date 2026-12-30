"""
build_rbxlx.py
Empacota todos os scripts Luau de src/ em um arquivo HadassaRPG_Capitulo1.rbxlx
pronto para dar 2 cliques e abrir diretamente no Roblox Studio!
"""

from html import escape as xml_escape
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).parent
SRC = ROOT / "src"
OUT = ROOT / "HadassaRPG_Capitulo1.rbxlx"

ref_counter = 0


def next_ref() -> str:
    global ref_counter
    ref_counter += 1
    return f"RBX{ref_counter:06d}"


def escape_cdata(text: str) -> str:
    return text.replace("]]>", "]]]]><![CDATA[>")


def script_item(class_name: str, name: str, source: str, indent: str = "      ") -> str:
    ref = next_ref()
    safe_name = xml_escape(name)
    safe_src = escape_cdata(source)
    return (
        f'{indent}<Item class="{class_name}" referent="{ref}">\n'
        f'{indent}  <Properties>\n'
        f'{indent}    <string name="Name">{safe_name}</string>\n'
        f'{indent}    <ProtectedString name="Source"><![CDATA[{safe_src}]]></ProtectedString>\n'
        f'{indent}  </Properties>\n'
        f'{indent}</Item>'
    )


def build_dir_scripts(folder: Path, indent: str) -> list[str]:
    items: list[str] = []
    for path in sorted(folder.iterdir()):
        if not path.is_file() or not path.name.endswith(".luau"):
            continue
        source = path.read_text(encoding="utf-8")
        if path.name.endswith(".server.luau"):
            cls = "Script"
            name = path.name[: -len(".server.luau")]
        elif path.name.endswith(".client.luau"):
            cls = "LocalScript"
            name = path.name[: -len(".client.luau")]
        else:
            cls = "ModuleScript"
            name = path.name[: -len(".luau")]
        items.append(script_item(cls, name, source, indent))
    return items


def main() -> None:
    shared_items = "\n".join(build_dir_scripts(SRC / "ReplicatedStorage" / "Shared", "        "))
    server_items = "\n".join(build_dir_scripts(SRC / "ServerScriptService", "      "))
    client_items = "\n".join(build_dir_scripts(SRC / "StarterPlayer" / "StarterPlayerScripts", "        "))

    rbxlx = f'''<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External>
  <External>nil</External>
  <Item class="Workspace" referent="{next_ref()}">
    <Properties>
      <string name="Name">Workspace</string>
      <bool name="StreamingEnabled">false</bool>
    </Properties>
  </Item>
  <Item class="Players" referent="{next_ref()}">
    <Properties>
      <string name="Name">Players</string>
      <bool name="CharacterAutoLoads">false</bool>
    </Properties>
  </Item>
  <Item class="Lighting" referent="{next_ref()}">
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
  <Item class="MaterialService" referent="{next_ref()}">
    <Properties>
      <string name="Name">MaterialService</string>
      <bool name="Use2022MaterialsXml">true</bool>
    </Properties>
  </Item>
  <Item class="ReplicatedStorage" referent="{next_ref()}">
    <Properties>
      <string name="Name">ReplicatedStorage</string>
    </Properties>
    <Item class="Folder" referent="{next_ref()}">
      <Properties>
        <string name="Name">Shared</string>
      </Properties>
{shared_items}
    </Item>
  </Item>
  <Item class="ServerScriptService" referent="{next_ref()}">
    <Properties>
      <string name="Name">ServerScriptService</string>
    </Properties>
{server_items}
  </Item>
  <Item class="StarterPlayer" referent="{next_ref()}">
    <Properties>
      <string name="Name">StarterPlayer</string>
    </Properties>
    <Item class="StarterPlayerScripts" referent="{next_ref()}">
      <Properties>
        <string name="Name">StarterPlayerScripts</string>
      </Properties>
{client_items}
    </Item>
  </Item>
</roblox>
'''
    OUT.write_text(rbxlx, encoding="utf-8")

    # Validação de XML bem-formado
    tree = ET.parse(OUT)
    root = tree.getroot()
    scripts = [el for el in root.iter("Item") if el.attrib.get("class") in {"Script", "LocalScript", "ModuleScript"}]
    print(f"Gerado com sucesso: {OUT} ({len(scripts)} scripts empacotados, XML valido!)")


if __name__ == "__main__":
    main()
