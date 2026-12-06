# MYTHRA / Depthkeep

An original **mobile dig-and-defend** voxel game: mine the world, fortify a keep, craft tools and guns, and survive the night horde.

This is **not** affiliated with DigitalDNA Games or CastleMiner.

## iOS IPA (Three.js in WKWebView)

The shippable iPhone app loads the full **Three.js** game from `web/` inside a thin SwiftUI + `WKWebView` shell (`GameWebView.swift`). That is the textured voxel look with craft/inventory HUD — not the experimental SceneKit port.

```bash
./scripts/sync-web-to-ios.sh   # copies Depthkeep/web → ios/Depthkeep/web
open Depthkeep/ios/Depthkeep.xcodeproj
```

GitHub Actions (`MYTHRA iOS`) syncs web, builds, and uploads **Depthkeep-IPA**.

Bundle ID: `games.depthkeep.app`. Landscape, iOS 16+.

Native SceneKit sources under `ios/Depthkeep/Game/` and `UI/` are kept as an alternate port; they are **not** in the app target.

## Web (desktop / Safari)

```bash
cd Depthkeep/web
npm start
```

Open `http://127.0.0.1:8765`.
