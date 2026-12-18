class_name PlayerVisuals
extends RefCounted

## Rendu d'un personnage : corps blanc translucide redressé (vue oblique 45°), halo de
## clan, mains flottantes, arme, traînée, barre de vie et animations procédurales.
## Responsabilité unique : câbler ces éléments et les rafraîchir.

const BODY_ALPHA: float = 0.85
const BODY_WHITE: Color = Color(0.94, 0.97, 1.0, BODY_ALPHA)
const BODY_ENEMY: Color = Color(1.0, 0.76, 0.78, BODY_ALPHA)
const HALO_RADIUS: float = 30.0

var _player: Player = null
var _root: Node2D = null
var _rig: Node2D = null
var _name_tag: Label = null
var _halo: Sprite2D = null
var _facing: float = 0.0

var _body_visual: PlayerBodyVisual = null
var _weapon_visual: PlayerWeaponVisual = null
var _marker: PlayerMarker = null
var _bar: PlayerHealthBar = null
var _hands: PlayerHands = null
var _trail: PlayerTrail = null
var _anim: PlayerAnim = null


func _init(player: Player) -> void:
	_player = player


## Récupère les noeuds de la scène et branche tous les éléments : appelé par Player.
func setup() -> void:
	_root = _player.get_node("Visual") as Node2D
	_rig = _player.get_node_or_null("Rig") as Node2D
	_name_tag = _player.get_node("NameTag") as Label
	_name_tag.visible = false
	Oblique.upright(_root)
	Oblique.upright(_name_tag)
	Oblique.upright(_player.get_node("HealthBar") as Node2D)
	SoftShadow.attach(_player, Player.BODY_RADIUS + 5.0)
	_halo = SoftGlow.attach(_root, HALO_RADIUS, accent_color())
	_body_visual = PlayerBodyVisual.new()
	_body_visual.setup(_root, _rig)
	_weapon_visual = PlayerWeaponVisual.new()
	_weapon_visual.setup(_player)
	_marker = PlayerMarker.new()
	_marker.setup(_player)
	_bar = PlayerHealthBar.new()
	_bar.setup(_player)
	_hands = PlayerHands.new()
	_hands.setup(_rig, accent_color())
	_trail = PlayerTrail.new(_player)
	_trail.setup(accent_color())
	_anim = PlayerAnim.new(_player)
	_anim.setup(_root)
	refresh_body()
	refresh_weapon()
	refresh_health()
	_marker.refresh(_player)
	_bar.set_shield_visible(_player.health.has_shield)


## Corps blanc translucide ; un ennemi tire un peu vers le rose pour rester lisible.
func body_color() -> Color:
	return BODY_ENEMY if _player.is_bot else BODY_WHITE


## Couleur du clan (halo, mains, arme, viseur) ; rouge clair pour un bot.
func accent_color() -> Color:
	return Color(1.0, 0.62, 0.62) if _player.is_bot else ClanData.accent_color(_player.clan)


func visual_root() -> Node2D:
	return _root


## Redessine le corps à la forme du clan et recolore halo, mains et traînée.
func refresh_body() -> void:
	var shape: int = ClanData.Clan.SCOUT if _player.is_bot else _player.clan
	_body_visual.refresh(shape, Player.BODY_RADIUS, body_color(), accent_color())
	if _halo != null:
		SoftGlow.recolor(_halo, HALO_RADIUS, accent_color())
	_hands.paint(accent_color())
	_trail.recolor(accent_color())


func refresh_weapon() -> void:
	_weapon_visual.refresh(_player.inventory.weapon, accent_color())


func refresh_health() -> void:
	_bar.refresh()


func set_protected(value: bool) -> void:
	_body_visual.set_protected(value)


func set_shield_visible(visible: bool) -> void:
	_bar.set_shield_visible(visible)


## Orienté vers une direction : le repère de visée tourne, pas le corps (vue oblique).
func set_facing(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	_facing = direction.angle()
	if _rig != null:
		_rig.rotation = _facing


## Orientation actuelle du viseur (utilisée par la réplication réseau).
func facing() -> float:
	return _facing


func set_scale_factor(value: float) -> void:
	_anim.set_base_scale(value)


## Recul : le corps et les mains reculent quand on frappe ou qu'on est touché.
func recoil(strength: float = 1.0) -> void:
	_anim.recoil(strength)
	_hands.recoil(strength)


func trigger_flash() -> void:
	_anim.trigger_flash()


## Animation par image : respiration, mains, traînée et libellé (voir PlayerAnim).
func tick(delta: float) -> void:
	_anim.tick(delta)
	_hands.tick(delta)
	_trail.tick(delta)
	if _name_tag.text != _player.player_label:
		_name_tag.text = _player.player_label


func show_dead() -> void:
	_body_visual.show_dead()
	_weapon_visual.set_visible(false)
	if _halo != null:
		_halo.visible = false
	_trail.clear()
