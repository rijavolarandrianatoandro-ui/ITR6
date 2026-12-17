class_name PlayerDrop
extends RefCounted

## Phase de largage : transport dans l'avion, chute de 3 s et atterrissage.
## Responsabilité unique : gérer l'embarquement, la chute et le retour au sol.

const FALL_DURATION: float = 3.0
const FALL_SCALE: float = 0.35
const DRIFT_SPEED: float = 95.0
const PLANE_SCALE: float = 0.55
const LANDING_PULSE: float = 38.0

var carried_plane: DropPlane = null
var fall_time: float = 0.0

var _player: Player = null


func _init(player: Player) -> void:
	_player = player


## Le joueur suit l'avion tant qu'il est à bord.
func update_in_plane() -> void:
	if carried_plane != null and is_instance_valid(carried_plane):
		_player.global_position = carried_plane.global_position
		_player.visuals.set_scale_factor(PLANE_SCALE)


## Chute libre : dérive légère et rétrécissement visuel jusqu'à l'atterrissage.
func update_falling(delta: float) -> void:
	fall_time += delta
	var progress: float = clampf(fall_time / FALL_DURATION, 0.0, 1.0)
	_player.visuals.set_scale_factor(lerpf(1.0, FALL_SCALE, progress))
	var drift: Vector2 = _player.control_dir() * DRIFT_SPEED
	_player.velocity = drift
	_player.move_and_slide()
	_player.visuals.set_facing(_player.aim_dir if drift == Vector2.ZERO else drift)
	if fall_time >= FALL_DURATION:
		land()


## Bouton ACTION pendant le vol : le joueur saute en parachute.
func jump() -> void:
	if _player.state != Player.State.IN_PLANE:
		return
	if carried_plane != null and is_instance_valid(carried_plane):
		carried_plane.unboard(_player)
	carried_plane = null
	_player.state = Player.State.FALLING
	fall_time = 0.0
	_player.velocity = Vector2.ZERO
	_player.visuals.set_scale_factor(1.0)
	# Protégé dès le saut : la descente compte (les bots ignorent le parachutiste).
	_player.health.start_protection(FALL_DURATION + PlayerHealth.LANDING_GRACE)
	_player.notify_state_changed()


func land() -> void:
	_player.state = Player.State.ALIVE
	_player.visuals.set_scale_factor(1.0)
	# Quelques secondes pour souffler : sans ça, un joueur qui atterrit au milieu
	# des bots est éliminé avant d'avoir pu ramasser un bâton.
	_player.health.start_protection(PlayerHealth.LANDING_GRACE)
	PlayerWorld.popup(_player, "Protégé %d s" % int(PlayerHealth.LANDING_GRACE),
		Color(0.7, 0.95, 1.0))
	PlayerWorld.pulse(_player, _player.global_position, _player.visuals.accent_color(), LANDING_PULSE)
	_player.notify_state_changed()
