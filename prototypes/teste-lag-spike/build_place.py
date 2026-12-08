# PROTOTYPE - NOT FOR PRODUCTION
# Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
# Date: 2026-12-08
#
# Builds TesteLag.rbxlx (baseplate + spawn + every script of this test) so it opens with a
# double-click, without Rojo. Same tree as default.project.json.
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


def part(cls, name, pos, size, rgb):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{name}</string>'
        f'<bool name="Anchored">true</bool>'
        f'{cframe("CFrame", *pos)}{vec3("size", *size)}{color(*rgb)}'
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


def container(cls, name, children, props=""):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties><string name="Name">{name}</string>{props}</Properties>'
        + "".join(children)
        + "</Item>"
    )


def build():
    workspace = container(
        "Workspace",
        "Workspace",
        [
            part("Part", "Baseplate", (0, -8, 0), (512, 16, 512), (99, 95, 98)),
            part("SpawnLocation", "SpawnLocation", (0, 0.5, 0), (12, 1, 12), (163, 162, 165)),
        ],
    )
    replicated = container(
        "ReplicatedStorage",
        "ReplicatedStorage",
        [
            container(
                "Folder",
                "LagTestShared",
                [
                    script("ModuleScript", "Config", "shared/Config.luau"),
                    script("ModuleScript", "HitShapes", "shared/HitShapes.luau"),
                ],
            )
        ],
    )
    server = container(
        "ServerScriptService",
        "ServerScriptService",
        [
            container(
                "Folder",
                "LagTest",
                [
                    script("Script", "LagTestServer", "server/LagTestServer.server.luau"),
                    script("ModuleScript", "LagComp", "server/LagComp.luau"),
                    script("ModuleScript", "PositionHistory", "server/PositionHistory.luau"),
                    script("ModuleScript", "RttEstimator", "server/RttEstimator.luau"),
                    script("ModuleScript", "Tests", "server/Tests.luau"),
                ],
            )
        ],
    )
    starter = container(
        "StarterPlayer",
        "StarterPlayer",
        [
            container(
                "StarterPlayerScripts",
                "StarterPlayerScripts",
                [script("LocalScript", "LagTestClient", "client/LagTestClient.client.luau")],
            )
        ],
        '<bool name="EnableMouseLockOption">false</bool>',
    )
    return (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        + workspace
        + replicated
        + server
        + starter
        + "</roblox>\n"
    )


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "TesteLag.rbxlx")
    with open(out, "w", encoding="utf-8") as f:
        f.write(build())
    print(out)
