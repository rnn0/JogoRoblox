# PROTOTYPE - NOT FOR PRODUCTION
# Question: Does combo + ability + dodge combat with a freshly rolled power feel impactful, and make the player want to roll again?
# Date: 2026-12-08
#
# Builds LutaRoleta.rbxlx: a ready-to-open Roblox place (baseplate + spawn + both
# prototype scripts), so the playtester double-clicks it instead of pasting code.
# Usage: python3 build_place.py [output_path]

import os
import sys
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
_ref = 0


def ref():
    global _ref
    _ref += 1
    return f"RBX{_ref}"


def cframe(name, x, y, z):
    rot = "<R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22>"
    return f'<CoordinateFrame name="{name}"><X>{x}</X><Y>{y}</Y><Z>{z}</Z>{rot}</CoordinateFrame>'


def vec3(name, x, y, z):
    return f'<Vector3 name="{name}"><X>{x}</X><Y>{y}</Y><Z>{z}</Z></Vector3>'


def color(r, g, b):
    return f'<Color3uint8 name="Color3uint8">{(0xFF << 24) | (r << 16) | (g << 8) | b}</Color3uint8>'


def part(cls, name, pos, size, rgb, extra=""):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{name}</string>'
        f'<bool name="Anchored">true</bool>'
        f'{cframe("CFrame", *pos)}{vec3("size", *size)}{color(*rgb)}{extra}'
        f"</Properties></Item>"
    )


def script(cls, name, path):
    with open(os.path.join(HERE, path), encoding="utf-8") as f:
        source = f.read()
    assert "]]>" not in source
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>'
        f'<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>'
        f"</Properties></Item>"
    )


def build():
    workspace = (
        f'<Item class="Workspace" referent="{ref()}"><Properties><string name="Name">Workspace</string></Properties>'
        + part("Part", "Baseplate", (0, -8, 0), (512, 16, 512), (99, 95, 98))
        + part("SpawnLocation", "SpawnLocation", (0, 0.5, 0), (12, 1, 12), (163, 162, 165))
        + "</Item>"
    )
    sss = (
        f'<Item class="ServerScriptService" referent="{ref()}"><Properties><string name="Name">ServerScriptService</string></Properties>'
        + script("Script", "CombatServer", "CombatServer.server.luau")
        + "</Item>"
    )
    starter = (
        f'<Item class="StarterPlayer" referent="{ref()}"><Properties><string name="Name">StarterPlayer</string>'
        '<bool name="EnableMouseLockOption">false</bool></Properties>'
        f'<Item class="StarterPlayerScripts" referent="{ref()}"><Properties><string name="Name">StarterPlayerScripts</string></Properties>'
        + script("LocalScript", "CombatClient", "CombatClient.client.luau")
        + "</Item></Item>"
    )
    return (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        + workspace
        + sss
        + starter
        + "</roblox>\n"
    )


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "LutaRoleta.rbxlx")
    with open(out, "w", encoding="utf-8") as f:
        f.write(build())
    print(out)
