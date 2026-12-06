# Zacro — OpenRealm

**OpenRealm** Godot 4 multiplayer client (RotMG-style bullet hell) with authoritative .NET server and in-engine map editor.

## Run

```bash
# Terminal 1 — game server (UDP :5000)
dotnet run --project OpenRealm/LastLight.Server/LastLight.Server.csproj

# Terminal 2 — Godot 4 .NET
# Open OpenRealm/godot-client/project.godot → Play
```

Main menu: **Play** (connect) or **Map Editor** (paint tiles / spawns / portals).

## Layout

| Path | Role |
|------|------|
| `OpenRealm/godot-client/` | Godot 4 C# client |
| `OpenRealm/LastLight.Server/` | Authoritative UDP game server |
| `OpenRealm/LastLight.Common/` | Shared packets, world gen, game data |
| `OpenRealm/godot-client/Data/` | Classes, items, enemies, rooms, maps |
| `OpenRealm/godot-client/scenes/MapEditor.tscn` | Map editor |

Details: [OpenRealm/README.md](OpenRealm/README.md)
