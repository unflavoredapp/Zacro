# OpenRealm legacy WebSocket protocol (optional)

GDScript helpers that speak the **binary WebSocket protocol** used by
[openrealm-data-legacy](https://github.com/ruusey/openrealm-data-legacy)’s HTML5
webclient (`ws://host:2223`, packet IDs / big-endian frames).

The playable Godot client under `../godot-client` uses **LastLight + LiteNetLib (UDP)**
by default. Use this folder only if you are connecting to a real OpenRealm Java
game server you operate and are licensed to use.

## Status

Scaffold for packet IDs and framing. Wire it into a Godot scene only when you
have a live OpenRealm game + data service to target.

## Not included

OpenRealm’s proprietary JSON, sprite sheets, or webclient sources are **not**
vendored here (all-rights-reserved upstream license + third-party RotMG-named art).
