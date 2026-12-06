# OpenRealm — Godot Client

A **Godot 4** multiplayer bullet-hell client for Zacro, built by combining:

1. **[LastLight](https://github.com/seand88/lastlight)** — working Godot C# client, LiteNetLib UDP netcode, authoritative C# server, scenes, HUD, prediction
2. **[OpenRealm data-legacy](https://github.com/ruusey/openrealm-data-legacy)** — schema / protocol reference for RotMG-style accounts, classes, enemies, and items (not vendored)

## Layout

| Path | Role |
|------|------|
| `godot-client/` | Godot 4 C# client (open in Godot 4.3+ with .NET enabled) |
| `godot-client/scenes/MapEditor.tscn` | **Map editor** (paint tiles, spawns, portals, save) |
| `godot-client/Data/Maps/` | Static map JSON authored by the editor |
| `LastLight.Server/` | Authoritative game server (UDP `:5000`) |
| `LastLight.Common/` | Shared packets + `GameData` + world generation |
| `protocol/` | Optional OpenRealm WebSocket codec scaffold (GDScript) |
| `scripts/import_openrealm_data.py` | Convert licensed OpenRealm JSON → client `Data/` |

## Map editor

Port of the OpenRealm web map editor’s map tools into Godot:

1. Open `godot-client/project.godot`
2. Main menu → **Map Editor** (or run `scenes/MapEditor.tscn`)
3. Paint tiles (Grass / Water / Wall / Sand), place player spawns, enemy spawns, portals, spawners
4. **Save** writes `Data/Maps/{id}.json`
5. **Register as Room** adds a `Style: Static` entry to `Rooms.json` so the server loads it

Sample static hub: `Data/Maps/map_nexus_plaza.json` (Nexus uses it by default).

## Quick start

### 1. Server

```bash
dotnet run --project LastLight.Server/LastLight.Server.csproj
```

### 2. Godot client

1. Install [Godot 4.3+](https://godotengine.org/) **.NET / Mono** build and .NET 9 SDK
2. Open `godot-client/project.godot`
3. Run the main scene
4. Enter a username and connect to `127.0.0.1`

Controls: **WASD** move · **Left click** shoot · **Space** enter portal

## Game data

Bundled sample data lives in `godot-client/Data/`:

- `Classes.json` — Barbarian, Assassin, Wizard, Archer, Paladin, Priest
- `Items.json` — weapons, armor, rings, potions
- `Enemies.json` — forest / dungeon foes
- `Rooms.json` — Nexus, Forest, Dungeon, Coastal

To import from a **local licensed** OpenRealm data tree:

```bash
python3 scripts/import_openrealm_data.py \
  --src /path/to/openrealm-data/.../resources/data \
  --dst godot-client/Data
```

Copy the same JSON into `LastLight.Common/Data/` so the server stays in sync.

## Networking notes

- **Default play path:** LastLight LiteNetLib UDP (client ↔ `LastLight.Server`)
- **Optional:** `protocol/` documents the legacy OpenRealm binary WebSocket frames for a future bridge to a Java OpenRealm game server

## iOS (Godot mobile)

OpenRealm runs on iPhone/iPad via Godot’s iOS export (landscape, twin-stick touch).

1. Install **Godot 4.3+ .NET** and iOS export templates  
2. Open `godot-client/project.godot`  
3. **Project → Export → iOS** (preset included: `export_presets.cfg`)  
4. Set your Apple Team ID / signing, then export to Xcode or IPA  

Or:

```bash
export GODOT=/path/to/Godot
APPLE_TEAM_ID=XXXXXXXX ./OpenRealm/scripts/export-ios.sh          # signed .ipa
# or without signing:
./OpenRealm/scripts/export-ios.sh --xcode                         # Xcode project
```

### CI vs IPA

The **`OpenRealm`** workflow (`Build server + Godot client`) only runs `dotnet build` — it never makes an IPA.

The **`OpenRealm iOS`** workflow (macOS) exports and uploads an artifact:

| Repo secret `APPLE_TEAM_ID` | Artifact |
|-----------------------------|----------|
| set (+ signing available)   | `OpenRealm.ipa` |
| missing                     | `OpenRealm-ios-xcode.zip` (open in Xcode → set Team → Archive) |

Touch: left stick move · right stick aim/fire · **ENTER** near portals.

## Deploy server (VPS)

```bash
# From repo root — needs SSH access to the VPS
export OPENREALM_VPS_HOST=YOUR.VPS.IP
export OPENREALM_VPS_USER=ubuntu          # or root
export OPENREALM_SSH_KEY=~/.ssh/id_ed25519  # optional

chmod +x OpenRealm/deploy/*.sh
./OpenRealm/deploy/deploy-remote.sh
```

That publishes the .NET server, rsyncs it to the VPS, installs a systemd unit
`openrealm-server`, and listens on **UDP 5000**. Open that port in the firewall.

Docker alternative on the VPS:

```bash
cd OpenRealm
docker build -t openrealm-server .
docker run -d --name openrealm-server --restart unless-stopped -p 5000:5000/udp openrealm-server
```

## Legal

See [ATTRIBUTION.md](ATTRIBUTION.md). OpenRealm proprietary assets/code are not included.
