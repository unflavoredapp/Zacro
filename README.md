# Zacro — OpenRealm

**OpenRealm** Godot 4 multiplayer client (RotMG-style bullet hell) for desktop and **iOS**, with authoritative .NET server and map editor.

## Run (desktop)

```bash
# Terminal 1 — game server (UDP :5000)
dotnet run --project OpenRealm/LastLight.Server/LastLight.Server.csproj

# Terminal 2 — Godot 4 .NET
# Open OpenRealm/godot-client/project.godot → Play
```

## iOS

Export from Godot 4 .NET with the included **iOS** preset (`OpenRealm/godot-client/export_presets.cfg`), or:

```bash
./OpenRealm/scripts/export-ios.sh
```

Twin-stick touch controls are built in. Point the client at your VPS host (UDP 5000).

Details: [OpenRealm/README.md](OpenRealm/README.md)
