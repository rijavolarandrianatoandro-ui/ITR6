class_name RTSBotFSM
extends RefCounted

## FSM lisible d'un bot RTS : récolte, retour base, exploration, combat, repli.

enum State { GATHER, RETURN_TO_BASE, EXPLORE, ENGAGE, RETREAT, DEAD }

const MINING_REACH: float = 2.2
const LOW_HEALTH_RATIO: float = 0.28
const SAFE_HEALTH_RATIO: float = 0.58
const ATTACK_REACH: float = 4.0

var actor: Prototype3DBot = null
var state: State = State.GATHER
var target: Node3D = null
var next_decision: float = 0.0
var last_enemy_position: Vector3 = Vector3.ZERO
var state_time: float = 0.0
var target_resource: Prototype3DResource = null


func setup(owner: Prototype3DBot) -> void:
	actor = owner
	state = State.GATHER


func think(delta: float) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.alive:
		state = State.DEAD
		return
	state_time += delta
	next_decision -= delta
	if next_decision > 0.0:
		return
	next_decision = actor.think_interval
	var enemy: Prototype3DActor = _nearest_enemy()
	if actor.hp / maxf(actor.hp_max, 1.0) < LOW_HEALTH_RATIO:
		_change(State.RETREAT)
	elif enemy != null and state != State.RETREAT:
		target = enemy
		last_enemy_position = enemy.global_position
		_change(State.ENGAGE)
	elif state == State.RETREAT and actor.hp / maxf(actor.hp_max, 1.0) < SAFE_HEALTH_RATIO:
		return
	elif state == State.ENGAGE or state == State.RETREAT:
		target = null
		_change(State.GATHER)
	if state == State.GATHER or state == State.EXPLORE:
		if target_resource != null and (not is_instance_valid(target_resource) \
			or not target_resource.is_inside_tree()):
			target_resource = null
		_select_resource_or_explore()
	elif state == State.RETURN_TO_BASE and actor.global_position.distance_to(actor.home_position) < 2.5:
		actor.deposit_cargo()
		_change(State.GATHER)
	if target != null and (not is_instance_valid(target) or not target.is_inside_tree()):
		target = null
		if state == State.ENGAGE:
			_change(State.GATHER)
	if state == State.RETREAT and actor.global_position.distance_to(actor.home_position) < 2.5:
		_change(State.GATHER)


func desired_position() -> Vector3:
	match state:
		State.GATHER:
			if target_resource != null and is_instance_valid(target_resource) \
				and target_resource.is_inside_tree():
				return target_resource.global_position
			return actor.wander_target
		State.RETURN_TO_BASE:
			return actor.home_position
		State.EXPLORE:
			return actor.wander_target
		State.ENGAGE:
			if target != null and is_instance_valid(target) and target.is_inside_tree() \
				and target is Prototype3DActor:
				return (target as Prototype3DActor).global_position
			return last_enemy_position
		State.RETREAT:
			return actor.home_position
	return actor.global_position


func arrived() -> void:
	match state:
		State.GATHER:
			if target_resource != null and is_instance_valid(target_resource) \
				and target_resource.is_inside_tree():
				actor.aim = (target_resource.global_position - actor.global_position).normalized()
				actor.harvest()
				if not is_instance_valid(target_resource):
					target_resource = null
			_change(State.RETURN_TO_BASE if actor.wood + actor.stone >= actor.carry_capacity else State.EXPLORE)
		State.RETURN_TO_BASE:
			actor.deposit_cargo()
			_change(State.GATHER)
		State.EXPLORE:
			actor.choose_wander_target()
			_change(State.GATHER)
		State.ENGAGE:
			if target != null and is_instance_valid(target) and target.is_inside_tree() \
				and target is Prototype3DActor:
				var enemy: Prototype3DActor = target as Prototype3DActor
				if enemy.alive:
					var offset: Vector3 = enemy.global_position - actor.global_position
					offset.y = 0.0
					actor.aim = offset.normalized()
					if offset.length() <= ATTACK_REACH or actor.weapon == Crafting.Weapon.BOW:
						actor.attack()
			else:
				_change(State.EXPLORE)
		State.RETREAT:
			if actor.global_position.distance_to(actor.home_position) < 3.0:
				_change(State.GATHER)


func _select_resource_or_explore() -> void:
	target_resource = actor.world.nearest_resource(actor.global_position, actor.resource_sight)
	if target_resource != null:
		_change(State.GATHER)
	else:
		_change(State.EXPLORE)
		actor.choose_wander_target()


func _nearest_enemy() -> Prototype3DActor:
	var closest: Prototype3DActor = null
	var best_distance: float = actor.sight_distance
	for node: Node in actor.get_tree().get_nodes_in_group("prototype_damageable"):
		var candidate: Prototype3DActor = node as Prototype3DActor
		if candidate == null or candidate == actor or not candidate.alive \
				or candidate.protected > 0.0:
			continue
		if actor.world != null and actor.world.bots_allied(actor, candidate):
			continue
		var distance: float = actor.global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			closest = candidate
			best_distance = distance
	return closest


func _change(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	state_time = 0.0
