class_name HudSticks
extends RefCounted

## Joysticks tactiles du HUD : régions d'écran (gauche = déplacement, droite =
## visée) et transmission du vecteur de visée au joueur local.
## Responsabilité unique : les deux sticks virtuels et leurs zones d'activation.

var _hud: GameHud = null
var _move: VirtualJoystickDX = null
var _aim: VirtualJoystickDX = null
var _player: Player = null


func setup(hud: GameHud) -> void:
	_hud = hud
	_move = hud.get_node_or_null("Joystick") as VirtualJoystickDX
	_aim = hud.get_node_or_null("AimJoystick") as VirtualJoystickDX
	configure_regions()
	hud.get_viewport().size_changed.connect(configure_regions)
	if _aim != null:
		_aim.joystick_moved.connect(_on_aim_moved)
		_aim.joystick_released.connect(_on_aim_released)


func bind_player(player: Player) -> void:
	_player = player


## Moitié basse-gauche pour se déplacer, moitié basse-droite pour viser.
func configure_regions() -> void:
	var size: Vector2 = _hud.get_viewport().get_visible_rect().size
	_place(_move, 0.0, size.y * 0.5, size.x * 0.5, size.y * 0.5)
	_place(_aim, size.x * 0.5, size.y * 0.5, size.x * 0.5, size.y * 0.5)


func _place(stick: VirtualJoystickDX, x: float, y: float, w: float, h: float) -> void:
	if stick == null:
		return
	stick.use_active_region = true
	stick.region_x = x
	stick.region_y = y
	stick.region_w = w
	stick.region_h = h


## Glisser sur la moitié droite oriente la visée et déclenche le tir (PlayerInput).
func _on_aim_moved(direction: Vector2) -> void:
	if _player != null:
		_player.set_aim_stick(direction)


func _on_aim_released() -> void:
	if _player != null:
		_player.set_aim_stick(Vector2.ZERO)
