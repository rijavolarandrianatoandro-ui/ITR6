class_name HudStats
extends RefCounted

## Panneau de statistiques du HUD : barre de PV, bouclier, ressources, arme et
## éliminations. Responsabilité unique : rafraîchir ces libellés depuis le joueur
## local, sans toucher aux boutons ni aux messages contextuels.

const HP_BAR_WIDTH: float = 242.0
const HP_BAR_HEIGHT: float = 14.0
const SHIELD_BAR_HEIGHT: float = 5.0

var _hud: GameHud = null
var _clan_label: Label = null
var _hp_label: Label = null
var _hp_fill: ColorRect = null
var _shield_fill: ColorRect = null
var _wood_label: Label = null
var _stone_label: Label = null
var _weapon_label: Label = null
var _kills_label: Label = null
var _player: Player = null


func setup(hud: GameHud) -> void:
	_hud = hud
	_clan_label = hud.get_node_or_null("StatsPanel/ClanLabel") as Label
	_hp_label = hud.get_node_or_null("StatsPanel/HpLabel") as Label
	_hp_fill = hud.get_node_or_null("StatsPanel/HpBarFill") as ColorRect
	_shield_fill = hud.get_node_or_null("StatsPanel/ShieldFill") as ColorRect
	_wood_label = hud.get_node_or_null("StatsPanel/WoodLabel") as Label
	_stone_label = hud.get_node_or_null("StatsPanel/StoneLabel") as Label
	_weapon_label = hud.get_node_or_null("StatsPanel/WeaponLabel") as Label
	_kills_label = hud.get_node_or_null("StatsPanel/KillsLabel") as Label


## Branche le panneau sur le joueur local et affiche son état complet.
func bind(player: Player) -> void:
	_player = player
	player.health_changed.connect(refresh_health)
	player.inventory_changed.connect(refresh_inventory)
	player.stats_changed.connect(refresh_stats)
	player.weapon_changed.connect(refresh_weapon)
	if _clan_label != null:
		_clan_label.text = "%s  (%s)" % [ClanData.display_name(player.clan), player.player_label]
	refresh_health(player.health.hp, player.health.max_hp, player.health.shield)
	refresh_inventory(player.inventory.wood, player.inventory.stone)
	refresh_stats()
	refresh_weapon(player.inventory.weapon)


func refresh_health(hp: float, hp_max: float, shield: float) -> void:
	var ratio: float = clampf(hp / maxf(hp_max, 1.0), 0.0, 1.0)
	if _hp_fill != null:
		_hp_fill.size = Vector2(HP_BAR_WIDTH * ratio, HP_BAR_HEIGHT)
		_hp_fill.color = Color(0.85, 0.25, 0.2).lerp(Color(0.35, 0.85, 0.3), ratio)
	if _shield_fill != null:
		_shield_fill.visible = shield > 0.0
		_shield_fill.size = Vector2(
			HP_BAR_WIDTH * clampf(shield / Crafting.SHIELD_BONUS_HP, 0.0, 1.0), SHIELD_BAR_HEIGHT)
	if _hp_label != null:
		var shield_text: String = "  bouclier %d" % int(shield) if shield > 0.0 else ""
		_hp_label.text = "PV %d / %d%s" % [int(ceil(hp)), int(hp_max), shield_text]


func refresh_inventory(wood: int, stone: int) -> void:
	if _wood_label != null:
		_wood_label.text = "Bois : %d" % wood
	if _stone_label != null:
		_stone_label.text = "Pierre : %d" % stone
	if _hud != null and _hud.craft_menu != null and _hud.craft_menu.visible:
		_hud.craft_menu.refresh()


## Après un craft : le panneau se resynchronise sur le joueur.
func refresh_from_player() -> void:
	if _player == null:
		return
	refresh_inventory(_player.inventory.wood, _player.inventory.stone)


func refresh_stats() -> void:
	if _player == null or _kills_label == null:
		return
	_kills_label.text = "Éliminations : %d   |   Vitesse %d   |   Récolte %d" % [
		_player.kills, int(_player.speed), int(_player.harvest_power)]


func refresh_weapon(weapon_id: int) -> void:
	if _weapon_label != null:
		_weapon_label.text = "Arme : %s" % Crafting.weapon_name(weapon_id)
