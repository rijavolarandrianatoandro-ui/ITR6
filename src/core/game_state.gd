extends Node
## Autoload "GameState" : état partagé entre le menu principal et la partie.

enum Mode { SOLO, MULTIPLAYER }
enum Backend { NONE, ENET, GDSYNC }

var mode: Mode = Mode.SOLO
var backend: Backend = Backend.NONE
var clan: int = ClanData.Clan.WARRIOR
var bot_count: int = 6
var match_seed: int = 0
var join_address: String = "127.0.0.1"
var net_port: int = 27015
var lobby_name: String = "ITR2006"
var start_delay: float = 1.0

func is_multiplayer() -> bool:
	return mode == Mode.MULTIPLAYER and backend != Backend.NONE

func is_networked() -> bool:
	return is_multiplayer()

## Prépare une partie solo (le seed est tiré localement).
func start_solo(clan_id: int, bots: int) -> void:
	mode = Mode.SOLO
	backend = Backend.NONE
	clan = clan_id
	bot_count = clampi(bots, 0, 12)
	match_seed = randi()

## Prépare une partie multijoueur. Le seed de la carte doit être identique
## sur tous les pairs : il est fourni par l'hôte.
func start_multiplayer(backend_id: Backend, clan_id: int, seed_value: int = 0) -> void:
	mode = Mode.MULTIPLAYER
	backend = backend_id
	clan = clan_id
	bot_count = 0
	match_seed = seed_value if seed_value != 0 else randi()
