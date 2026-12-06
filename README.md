# Mythra

First-person voxel survival game for iOS — mine, craft, and explore a procedurally generated block world.

## Features

- Procedural voxel terrain (hills, deserts, caves ore, trees, loot blocks)
- First-person touch controls (move stick + look pad)
- Health / energy HUD, distance readout, lantern
- Hotbar, crate ↔ inventory transfer, crafting (materials & structures)
- Break / place blocks with resource drops

## Project layout

```
Mythra/
  project.yml          # XcodeGen spec
  Mythra/
    App/               # SwiftUI entry + title screen
    Engine/            # Chunks, noise, meshing, world
    Game/              # Game state + SceneKit view
    UI/                # HUD, hotbar, inventory, crafting
.github/workflows/ios.yml
```

## Local build (macOS)

```bash
brew install xcodegen
cd Mythra
xcodegen generate
open Mythra.xcodeproj
```

Or from the repo root:

```bash
./scripts/generate-xcode.sh
```

Build & run on an iPhone / iPad simulator from Xcode (iOS 16+).

## GitHub Actions

Workflow: [`.github/workflows/ios.yml`](.github/workflows/ios.yml)

| Trigger | Job |
|---------|-----|
| Push / PR | Generate Xcode project with XcodeGen → `xcodebuild` for **iOS Simulator** → upload `.app` artifact |
| Manual / tag | Optional Release archive / IPA stub (`APPLE_DEVELOPMENT_TEAM` secret enables signing) |

Artifacts:

- `Mythra-Simulator-Build` — Debug simulator `.app`
- `Mythra-Archive` — archive/IPA when the archive job runs

### Optional signing secrets

| Secret | Purpose |
|--------|---------|
| `APPLE_DEVELOPMENT_TEAM` | Apple Developer Team ID for Automatic signing on archive |

Without secrets, CI still produces an unsigned simulator build on every push.

## Controls

| Control | Action |
|---------|--------|
| Left stick | Move |
| Right pad | Look |
| Break | Mine targeted block |
| Place | Place selected hotbar block |
| Bag | Crate / inventory |
| Craft | Crafting bench |
| Lantern | Toggle omni light |
