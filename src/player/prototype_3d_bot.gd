class_name Prototype3DBot
extends Prototype3DActor

## Agent de décision autonome; les mouvements passent par une grille A*.

const SIGHT_DISTANCE: float = 14.0
const THINK_INTERVAL: float = 0.32
const RESOURCE_SIGHT: float = 20.0
const KEEP_DISTANCE: float = 2.0

var think_interval: float = THINK_INTERVAL
var sight_distance: float = SIGHT_DISTANCE
var resource_sight: float = RESOURCE_SIGHT
var wander_target: Vector3 = Vector3.ZERO
var fsm: RTSBotFSM = RTSBotFSM.new()
var pathfinder: RTSBotPathfinder = RTSBotPathfinder.new()
var path: PackedVector3Array = PackedVector3Array()
var path_index: int = 0
var repath_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_state: int = -1


func setup_bot(owner_world: Prototype3D, index: int, location: Vector3) -> void:
	position = location
	_rng.seed = hash("%d:%d" % [GameState.match_seed, index])
	configure(owner_world, index % 3, true)
	weapon = Crafting.Weapon.BOW if index % 3 == 0 else Crafting.Weapon.FISTS
	wander_target = location
	fsm.setup(self)
	pathfinder.setup(owner_world, owner_world.map_generator)


func get_move_direction() -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	# Pendant une action (attaque/capacité/super/récolte), le bot ne bouge pas.
	if animation_controller != null and animation_controller.is_action_locked():
		return Vector3.ZERO
	fsm.think(get_physics_process_delta_time())
	if fsm.state == RTSBotFSM.State.ENGAGE and fsm.target != null \
			and not is_instance_valid(fsm.target):
		fsm.target = null
		fsm.state = RTSBotFSM.State.GATHER
	var target_position: Vector3 = fsm.desired_position()
	if fsm.state == RTSBotFSM.State.ENGAGE and fsm.target != null \
			and is_instance_valid(fsm.target) and fsm.target is Prototype3DActor:
		var enemy: Prototype3DActor = fsm.target as Prototype3DActor
		var toward: Vector3 = enemy.global_position - global_position
		toward.y = 0.0
		if toward.length() <= KEEP_DISTANCE:
			return Vector3.ZERO
	elif global_position.distance_to(target_position) < 1.8:
		fsm.arrived()
		return Vector3.ZERO
	_update_path(target_position)
	if path_index >= path.size():
		return Vector3.ZERO
	var next_point: Vector3 = path[path_index]
	var direction: Vector3 = next_point - global_position
	direction.y = 0.0
	if direction.length() < 1.0 and path_index < path.size() - 1:
		path_index += 1
		next_point = path[path_index]
		direction = next_point - global_position
		direction.y = 0.0
	if direction.length_squared() < 0.001:
		return Vector3.ZERO
	return direction.normalized()


func process_actions() -> void:
	if not is_inside_tree():
		return
	if fsm.state == RTSBotFSM.State.ENGAGE:
		if fsm.target == null or not is_instance_valid(fsm.target):
			fsm.state = RTSBotFSM.State.GATHER
			return
		var enemy: Prototype3DActor = fsm.target as Prototype3DActor
		if enemy == null or not is_instance_valid(enemy) or not enemy.alive:
			return
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		if offset.length_squared() > 0.01:
			aim = offset.normalized()
		if offset.length() <= 3.0 or weapon == Crafting.Weapon.BOW:
			attack()
	elif fsm.state == RTSBotFSM.State.GATHER:
		if fsm.target_resource != null and not is_instance_valid(fsm.target_resource):
			fsm.target_resource = null
		var resource: Prototype3DResource = fsm.target_resource
		if resource != null and is_instance_valid(resource) and global_position.distance_to(resource.global_position) <= 2.7:
			aim = (resource.global_position - global_position).normalized()
			harvest()


func _update_path(target_position: Vector3) -> void:
	repath_left -= get_physics_process_delta_time()
	var changed_state: bool = fsm.state != _last_state
	if changed_state or repath_left <= 0.0 or path.is_empty() or path_index >= path.size():
		path = pathfinder.find_path(global_position, target_position)
		path_index = mini(1, path.size()) if path.size() > 1 else 0
		repath_left = 1.4
		_last_state = fsm.state


func _exit_tree() -> void:
	if fsm != null:
		fsm.state = RTSBotFSM.State.DEAD
