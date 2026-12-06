class_name PacketIds
## OpenRealm wire protocol packet IDs (legacy Java game server / webclient).
## Optional bridge — the playable Godot client uses LastLight/LiteNetLib by default.

const PLAYER_MOVE := 1
const UPDATE := 2
const OBJECT_MOVE := 3
const TEXT := 4
const HEARTBEAT := 5
const PLAYER_SHOOT := 6
const COMMAND := 7
const LOAD_MAP := 8
const LOAD := 9
const UNLOAD := 10
const USE_ABILITY := 11
const MOVE_ITEM := 12
const USE_PORTAL := 13
const TEXT_EFFECT := 14
const PLAYER_DEATH := 15
const REQUEST_TRADE := 16
const ACCEPT_TRADE := 17
const UPDATE_TRADE_SELECTION := 18
const UPDATE_TRADE := 19
const DEATH_ACK := 20
const CREATE_EFFECT := 21
const LOGIN_ACK := 22
const GLOBAL_PLAYER_POSITION := 23
const PLAYER_STATE := 24
const COMPACT_MOVE := 25
const PLAYER_POS_ACK := 26
const CONSUME_SHARD_STACK := 27
const INTERACT_TILE := 28
const OPEN_FORGE := 29
const FORGE_ENCHANT := 30
const FORGE_DISENCHANT := 31
const OPEN_FAME_STORE := 32
const BUY_FAME_ITEM := 33
const OPEN_POTION_STORAGE := 34
const POTION_STORAGE_UPDATE := 35
const POTION_STORAGE_MOVE := 36
const SPLIT_STACK := 37
const ABILITY_CAST_START := 38
const HOTBAR_SWAP := 39
const INVEST_SKILL_POINT := 40
const PARTY_UPDATE := 41
const CMD_LOGIN_REQUEST := 1

static func name_of(id: int) -> String:
	match id:
		PLAYER_MOVE: return "PLAYER_MOVE"
		UPDATE: return "UPDATE"
		OBJECT_MOVE: return "OBJECT_MOVE"
		TEXT: return "TEXT"
		HEARTBEAT: return "HEARTBEAT"
		PLAYER_SHOOT: return "PLAYER_SHOOT"
		COMMAND: return "COMMAND"
		LOAD_MAP: return "LOAD_MAP"
		LOAD: return "LOAD"
		UNLOAD: return "UNLOAD"
		LOGIN_ACK: return "LOGIN_ACK"
		PLAYER_STATE: return "PLAYER_STATE"
		PLAYER_POS_ACK: return "PLAYER_POS_ACK"
		_: return "PKT_%d" % id
