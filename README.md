# Zacro

Home of **MYTHRA** (Depthkeep) and the **OpenRealm** Godot multiplayer client.

## OpenRealm (Godot)

RotMG-style multiplayer client built on [LastLight](https://github.com/seand88/lastlight)’s Godot + LiteNetLib stack, with OpenRealm-inspired game data and an optional legacy WebSocket protocol bridge.

```bash
# Terminal 1 — game server
dotnet run --project OpenRealm/LastLight.Server/LastLight.Server.csproj

# Terminal 2 — open in Godot 4 .NET
# OpenRealm/godot-client/project.godot
```

Details: [OpenRealm/README.md](OpenRealm/README.md)

## MYTHRA / Depthkeep (web + iOS)

```bash
cd Depthkeep/web
npm start
```

Open `http://127.0.0.1:8765`.

```bash
bash Depthkeep/ios/sync-web.sh
open Depthkeep/ios/Depthkeep.xcodeproj
```

Or use `./scripts/generate-xcode.sh` / `./scripts/package-ipa.sh` when packaging an unsigned IPA via CI.
