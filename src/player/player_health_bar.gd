class_name PlayerHealthBar
extends RefCounted

## Barre de vie d'un personnage : fond, remplissage (rouge en bas, vert en haut) et
## jauge de bouclier au-dessus.
## Responsabilité unique : ces trois rectangles, rien d'autre.

const WIDTH: float = 34.0
const HEIGHT: float = 6.0

var _player: Player = null
var _bg: ColorRect = null
var _fill: ColorRect = null
var _shield: ColorRect = null


func setup(player: Player) -> void:
	_player = player
	var bar: Node2D = player.get_node_or_null("HealthBar") as Node2D
	if bar == null:
		return
	_bg = bar.get_node_or_null("Bg") as ColorRect
	_fill = bar.get_node_or_null("Fill") as ColorRect
	_shield = bar.get_node_or_null("Shield") as ColorRect


func refresh() -> void:
	if _fill == null or _player == null:
		return
	var ratio: float = clampf(_player.health.hp / maxf(_player.health.max_hp, 1.0), 0.0, 1.0)
	if _bg != null:
		_bg.size = Vector2(WIDTH + 2.0, HEIGHT)
	_fill.size = Vector2(WIDTH * ratio, HEIGHT - 2.0)
	_fill.color = Color(0.9, 0.25, 0.2).lerp(Color(0.35, 0.85, 0.3), ratio)
	if _shield != null:
		_shield.visible = _player.health.shield > 0.0
		_shield.size = Vector2(
			WIDTH * clampf(_player.health.shield / Crafting.SHIELD_BONUS_HP, 0.0, 1.0), 3.0)


func set_shield_visible(value: bool) -> void:
	if _shield != null:
		_shield.visible = value
