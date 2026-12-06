# Attribution

## LastLight (Godot client + server)

The playable multiplayer stack under `godot-client/`, `LastLight.Common/`, and
`LastLight.Server/` is adapted from:

- https://github.com/seand88/lastlight

Copyright (c) seand88 and contributors. Upstream repository did not ship a
LICENSE file at the time of import; retain this attribution and review
upstream terms before redistribution.

## OpenRealm data / webclient (reference only)

Protocol layout and JSON schema ideas were studied from the public legacy
snapshot:

- https://github.com/ruusey/openrealm-data-legacy

Copyright (c) 2024–2026 Robert Usey. All rights reserved. That project’s
assets and code are **not** copied into this repository. If you have a license
to use OpenRealm data locally, convert it with:

```bash
python3 scripts/import_openrealm_data.py \
  --src /path/to/openrealm-data-legacy/src/main/resources/data \
  --dst godot-client/Data
```

Bundled `Data/*.json` and pixel art under `godot-client/assets/` are original
LastLight / Zacro sample content, not OpenRealm or Realm of the Mad God assets.
