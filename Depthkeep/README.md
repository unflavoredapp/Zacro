# MYTHRA / Depthkeep

An original **mobile dig-and-defend** voxel game: mine the world, fortify a keep, craft tools and guns, and survive the night horde.

This is **not** affiliated with DigitalDNA Games or CastleMiner.

## iOS (native Swift / SceneKit) — IPA

The shippable app is **native Swift** under `ios/Depthkeep`:

| JS module (`web/js`) | Swift port |
| --- | --- |
| `blocks.js` | `Game/Blocks.swift` |
| `noise.js` + `world.js` | `Game/Noise.swift`, `Game/World.swift` |
| `player.js` | `Game/Player.swift` |
| `zombies.js` | `Game/Zombies.swift` |
| `main.js` / game loop | `Game/GameEngine.swift` |
| HUD / craft / touch | `UI/*.swift` + `ContentView.swift` |

Open `ios/Depthkeep.xcodeproj` in Xcode, pick a team, Run — or use GitHub Actions (`MYTHRA iOS`) to produce an IPA artifact.

Landscape, iOS 16+. Touch stick + look-drag + DIG / USE / ATK / JMP.

Bundle ID: `games.depthkeep.app`. App icon is the voxel keep mark in `Assets.xcassets/AppIcon.appiconset`.

CI refuses empty IPAs (must contain `Payload/Depthkeep.app/Depthkeep` + `Info.plist`) so sideload tools like zsign can find the binary.

Progress auto-saves to Documents (`depthkeep-save.json`).

## Web reference (smoke / desktop)

The original Three.js game still lives in `web/` for browser play and CI smoke:

```bash
cd Depthkeep/web
npm start
```

Open `http://127.0.0.1:8765`. The IPA no longer embeds this web bundle.
