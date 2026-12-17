class_name PlayerAim
extends RefCounted

## Visée du personnage, par ordre de priorité : second stick tactile, souris (si
## le joueur s'en sert), direction de déplacement. Une aide à la visée accroche
## l'ennemi le plus proche dans un cône quand on tire au doigt ou au bouton.
## Responsabilité unique : décider où pointe le personnage.

const STICK_DEADZONE: float = 0.22
const MOUSE_EPSILON: float = 2.0
const ASSIST_RANGE: float = 340.0
const ASSIST_HALF_ARC: float = 0.95

var stick: Vector2 = Vector2.ZERO
var stick_active: bool = false
var firing: bool = false
var assisted: bool = false

var _actor: Player = null
var _mouse_latched: bool = false
var _last_mouse: Vector2 = Vector2.ZERO
var _mouse_ready: bool = false


func _init(actor: Player) -> void:
	_actor = actor


## Second stick (HUD tactile) : vecteur de visée, ZERO au relâchement.
func set_stick(direction: Vector2) -> void:
	stick = direction
	stick_active = direction.length() > STICK_DEADZONE


func release_stick() -> void:
	set_stick(Vector2.ZERO)


## Met à jour aim_dir selon la source prioritaire et oriente le rendu.
func update(move_dir: Vector2) -> void:
	var viewport: Viewport = _actor.get_viewport()
	if viewport == null:
		return
	var mouse_screen: Vector2 = viewport.get_mouse_position()
	if not _mouse_ready:
		_mouse_ready = true
		_last_mouse = mouse_screen
	elif _mouse_moved(mouse_screen):
		_mouse_latched = true
	var direction: Vector2 = _desired(move_dir)
	if direction.length() < 0.01:
		direction = _actor.aim_dir
	assisted = false
	if _assist_eligible():
		direction = _with_assist(direction)
	if direction.length() > 0.01:
		_actor.aim_dir = direction.normalized()
		_actor.visuals.set_facing(_actor.aim_dir)


## Vrai quand la souris bouge à l'écran (jamais sur un écran tactile).
func _mouse_moved(mouse_screen: Vector2) -> bool:
	if DisplayServer.is_touchscreen_available():
		return false
	if mouse_screen.distance_squared_to(_last_mouse) < MOUSE_EPSILON:
		return false
	_last_mouse = mouse_screen
	return true


## Priorité : stick tactile, puis souris, puis direction de déplacement.
func _desired(move_dir: Vector2) -> Vector2:
	if stick_active:
		return stick
	if _mouse_latched:
		return _actor.get_global_mouse_position() - _actor.global_position
	return move_dir


## L'aide à la visée sert le tir au doigt ou au bouton, jamais la souris.
func _assist_eligible() -> bool:
	return firing and not _mouse_latched


## Accroche l'ennemi le plus proche devant soi (dans un cône).
func _with_assist(direction: Vector2) -> Vector2:
	var prey: Player = _nearest_enemy(direction)
	if prey == null:
		return direction
	assisted = true
	return prey.global_position - _actor.global_position


func _nearest_enemy(direction: Vector2) -> Player:
	var best: Player = null
	var best_distance: float = ASSIST_RANGE
	for node: Node in _actor.get_tree().get_nodes_in_group(Layers.GROUP_DAMAGEABLE):
		var other: Player = node as Player
		if other == null or other == _actor or other.is_bot == _actor.is_bot:
			continue
		if other.state == Player.State.DEAD:
			continue
		var to_target: Vector2 = other.global_position - _actor.global_position
		var distance: float = to_target.length()
		if distance > best_distance or distance < 1.0:
			continue
		if absf(direction.angle_to(to_target)) > ASSIST_HALF_ARC:
			continue
		best_distance = distance
		best = other
	return best
