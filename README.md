# Zacro — MYTHRA

Home of **MYTHRA** (Depthkeep), an original mobile dig-and-defend voxel survival game.

## Play (web)

```bash
cd Depthkeep/web
npm start
```

Open `http://127.0.0.1:8765`.

## iOS shell

```bash
bash Depthkeep/ios/sync-web.sh
open Depthkeep/ios/Depthkeep.xcodeproj
```

Or use `./scripts/generate-xcode.sh` / `./scripts/package-ipa.sh` when packaging an unsigned IPA via CI.

## What’s included

- Full catalog (shapes / materials), biomes, survival modes
- Construction projects (multi-stage blueprints → stamped structures)
- Level / XP progression
- Atmosphere: forest fog, canopy & blob shadows, break particles, foliage wind, night lighting
