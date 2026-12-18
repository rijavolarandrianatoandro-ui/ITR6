class_name Prototype3DBot
extends Prototype3DActor

## IA de la démo : récolte si elle ne voit personne, sinon poursuit et attaque.

const SIGHT_DISTANCE: float = 14.0
const KEEP_DISTANCE: float = 2.0
const THINK_INTERVAL: float = 0.35

var _target: Prototype3DActor = null
var _resource: Prototype3DResource = null
var _think: float = 0.0
var _wander: Vector3 = Vector3.FORWARD
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup_bot(owner_world: Prototype3D, index: int, location: Vector3) -> void:
	position = location
	_rng.seed = index * 7919 + 17
	_wander = Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
	configure(owner_world, index % 3, true)
	weapon = Crafting.Weapon.BOW if index % 3 == 0 else Crafting.Weapon.FISTS


func get_move_direction() -> Vector3:
	_think -= get_physics_process_delta_time()
	if _think <= 0.0:
		_think = THINK_INTERVAL
		_choose_target()
	if _target != null and is_instance_valid(_target) and _target.alive:
		var offset: Vector3 = _target.global_position - global_position
		offset.y = 0.0
		if offset.length() > KEEP_DISTANCE:
			return offset.normalized()
		return Vector3.ZERO
	if _resource != null and is_instance_valid(_resource):
		var to_resource: Vector3 = _resource.global_position - global_position
		to_resource.y = 0.0
		if to_resource.length() > 1.7:
			return to_resource.normalized()
	return _wander


func process_actions() -> void:
	if _target != null and is_instance_valid(_target) and _target.alive:
		var offset: Vector3 = _target.global_position - global_position
		offset.y = 0.0
		if offset.length_squared() > 0.01:
			aim = offset.normalized()
		if offset.length() < 3.0 or weapon == Crafting.Weapon.BOW:
			attack()
	elif _resource != null and is_instance_valid(_resource) \
			and global_position.distance_to(_resource.global_position) < 2.5:
		aim = (_resource.global_position - global_position).normalized()
		harvest()


func _choose_target() -> void:
	_target = null
	_resource = null
	var best_enemy: float = SIGHT_DISTANCE
	for node: Node in get_tree().get_nodes_in_group("prototype_damageable"):
		var actor: Prototype3DActor = node as Prototype3DActor
		if actor == null or actor == self or actor.is_bot or not actor.alive or actor.protected > 0.0:
			continue
		var distance: float = global_position.distance_to(actor.global_position)
		if distance < best_enemy:
			best_enemy = distance
			_target = actor
	if _target != null:
		return
	var best_resource: float = 12.0
	for node: Node in get_tree().get_nodes_in_group("prototype_resource"):
		var resource: Prototype3DResource = node as Prototype3DResource
		if resource == null:
			continue
		var distance: float = global_position.distance_to(resource.global_position)
		if distance < best_resource:
			best_resource = distance
			_resource = resource
	if _resource == null and _rng.randf() < 0.2:
		_wander = Vector3(_rng.randf_range(-1.0, 1.0), 0.0,
			_rng.randf_range(-1.0, 1.0)).normalized()
