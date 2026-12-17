class_name PlayerVisuals
extends RefCounted

## Rendu d'un personnage : polygones, arme, bouclier, barre de vie et étiquette.
## Responsabilité unique : dessiner et animer les formes géométriques.

const RING_SEGMENTS: int = 16
const HP_BAR_WIDTH: float = 34.0

var _player: Player = null
var _root: Node2D = null
var _body: Polygon2D = null
var _outline: Line2D = null
var _weapon: Line2D = null
var _shield: Line2D = null
var _arrow: Polygon2D = null
var _health_bar: Node2D = null
var _health_bg: ColorRect = null
var _health_fill: ColorRect = null
var _shield_fill: ColorRect = null
var _name_tag: Label = null

var _flash: float = 0.0


func _init(player: Player) -> void:
	_player = player


## Récupère les noeuds de la scène : appelé par Player._ready().
func setup() -> void:
	_root = _player.get_node("Visual") as Node2D
	_body = _root.get_node("Body") as Polygon2D
	_outline = _root.get_node("Outline") as Line2D
	_weapon = _root.get_node("WeaponLine") as Line2D
	_shield = _root.get_node("ShieldRing") as Line2D
	_arrow = _root.get_node("AimArrow") as Polygon2D
	_health_bar = _player.get_node("HealthBar") as Node2D
	_health_bg = _health_bar.get_node("Bg") as ColorRect
	_health_fill = _health_bar.get_node("Fill") as ColorRect
	_shield_fill = _health_bar.get_node("Shield") as ColorRect
	_name_tag = _player.get_node("NameTag") as Label
	refresh_body()
	refresh_weapon()
	refresh_health()
	set_shield_visible(_player.health.has_shield)


## Couleur du corps : rouge sombre pour un bot, couleur du clan sinon.
func body_color() -> Color: return Color(0.78, 0.18, 0.32) if _player.is_bot else ClanData.body_color(_player.clan)

## Couleur secondaire (arme, viseur, bouclier).
func accent_color() -> Color: return Color(1.0, 0.62, 0.62) if _player.is_bot else ClanData.accent_color(_player.clan)

func refresh_body() -> void:
	if _body == null: return
	var radius: float = Player.BODY_RADIUS
	var shape: int = ClanData.Clan.SCOUT if _player.is_bot else _player.clan
	var points: PackedVector2Array = ClanData.shape_points(shape, radius)
	_body.polygon = points
	_body.color = body_color()
	var shadow: Polygon2D = _root.get_node_or_null("Shadow") as Polygon2D
	if shadow != null: shadow.polygon = points
	var closed: PackedVector2Array = PackedVector2Array(points)
	if closed.size() > 0:
		closed.append(closed[0])
	_outline.points = closed
	_outline.default_color = Color(0.05, 0.05, 0.08, 0.85)
	_arrow.polygon = PackedVector2Array([
		Vector2(radius + 8.0, 0.0), Vector2(radius - 1.0, -5.0), Vector2(radius - 1.0, 5.0),
	])
	_arrow.color = accent_color()
	var ring: PackedVector2Array = PackedVector2Array()
	for i: int in range(RING_SEGMENTS):
		var angle: float = TAU * float(i) / float(RING_SEGMENTS)
		ring.append(Vector2(cos(angle), sin(angle)) * (radius + 7.0))
	_shield.points = ring
	_shield.closed = true
	_shield.width = 3.0
	_shield.default_color = Color(0.5, 0.82, 1.0, 0.95)


func refresh_weapon() -> void:
	if _weapon == null: return
	match _player.inventory.weapon:
		Crafting.Weapon.SPEAR:
			_weapon.points = PackedVector2Array([Vector2(10.0, 0.0), Vector2(44.0, 0.0)])
			_weapon.width = 5.0
			_weapon.default_color = Color(0.62, 0.42, 0.18)
		Crafting.Weapon.BOW:
			_weapon.points = PackedVector2Array([
				Vector2(14.0, -15.0), Vector2(24.0, 0.0), Vector2(14.0, 15.0)])
			_weapon.width = 4.0
			_weapon.default_color = Color(0.85, 0.7, 0.3)
		_:
			_weapon.points = PackedVector2Array([Vector2(12.0, -6.0), Vector2(20.0, 0.0), Vector2(12.0, 6.0)])
			_weapon.width = 4.0
			_weapon.default_color = accent_color()


func refresh_health() -> void:
	if _health_fill == null: return
	var ratio: float = clampf(_player.health.hp / maxf(_player.health.max_hp, 1.0), 0.0, 1.0)
	_health_bg.size = Vector2(HP_BAR_WIDTH + 2.0, 6.0)
	_health_fill.size = Vector2(HP_BAR_WIDTH * ratio, 4.0)
	_health_fill.color = Color(0.9, 0.25, 0.2).lerp(Color(0.35, 0.85, 0.3), ratio)
	_shield_fill.visible = _player.health.shield > 0.0
	_shield_fill.size = Vector2(
		HP_BAR_WIDTH * clampf(_player.health.shield / Crafting.SHIELD_BONUS_HP, 0.0, 1.0), 3.0)


func set_shield_visible(visible: bool) -> void:
	_shield.visible = visible


func set_facing(direction: Vector2) -> void:
	_root.rotation = direction.angle()


## Orientation actuelle du corps (utilisée par la réplication réseau).
func facing() -> float:
	return _root.rotation


func set_scale_factor(value: float) -> void:
	_root.scale = Vector2(value, value)


func trigger_flash() -> void:
	_flash = 1.0


## Animation par image : clignotement d'impact et libellé au-dessus de la tête.
func tick(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 4.0, 0.0)
		_root.modulate = Color(1.0 + _flash, 1.0 - _flash * 0.6, 1.0 - _flash * 0.6)
	else:
		_root.modulate = Color.WHITE
	if _name_tag.text != _player.player_label:
		_name_tag.text = _player.player_label


func show_dead() -> void:
	_body.color = Color(0.22, 0.22, 0.25)
	_arrow.visible = false
	_weapon.visible = false
	_shield.visible = false
