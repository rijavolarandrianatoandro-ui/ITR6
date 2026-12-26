extends Node
## Autoload "GameState" : etat partage entre le menu principal et la partie.

enum Mode { SOLO, BOT_VS_BOT }

var mode: Mode = Mode.SOLO
var clan: int = ClanData.Clan.WARRIOR
var bot_count: int = 6
var bot_team_count: int = 2
var map_selection: int = RTSMapCatalog.AUTO_MAP
var active_map: int = 0
var match_seed: int = 0


func is_bot_vs_bot() -> bool:
	return mode == Mode.BOT_VS_BOT


## Prepare une partie contre l'IA avec une carte et une graine fraiches.
func start_solo(clan_id: int, bots: int, selected_map: int = RTSMapCatalog.AUTO_MAP) -> void:
	mode = Mode.SOLO
	clan = clan_id
	bot_count = clampi(bots, 1, 12)
	map_selection = selected_map
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	match_seed = rng.randi()
	active_map = RTSMapCatalog.resolve_selection(map_selection, rng)


## Demarre une partie spectateur sans joueur controle; deux equipes de bots s'affrontent.
func start_bot_vs_bot(bots_per_team: int, selected_map: int = RTSMapCatalog.AUTO_MAP) -> void:
	mode = Mode.BOT_VS_BOT
	clan = ClanData.Clan.WARRIOR
	bot_team_count = clampi(bots_per_team, 1, 6)
	bot_count = bot_team_count * 2
	map_selection = selected_map
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	match_seed = rng.randi()
	active_map = RTSMapCatalog.resolve_selection(map_selection, rng)
