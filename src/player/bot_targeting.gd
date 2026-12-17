class_name BotTargeting
extends RefCounted

## Choix des cibles d'un bot : le joueur à vue, sinon la ressource la plus proche.
## Responsabilité unique : décider quoi viser et oublier ce qui n'est plus valable.

const SIGHT_RANGE: float = 360.0
const GATHER_RANGE: float = 1000.0
const CHASE_GIVE_UP: float = 620.0

var target_player: Player = null
var target_resource: InteractableResource = null


## Recalcul des cibles : priorité au joueur tant qu'il reste à portée de poursuite.
func refresh(actor: Bot) -> void:
	if has_player():
		if actor.global_position.distance_to(target_player.global_position) > CHASE_GIVE_UP:
			target_player = null
		else:
			target_resource = null
			return
	var seen: Player = find_nearest_player(actor)
	if seen != null:
		target_player = seen
		target_resource = null
		return
	target_player = null
	if not has_resource():
		target_resource = find_nearest_resource(actor)


## Vrai si la cible joueur est encore valable (vivante et dans l'arbre).
func has_player() -> bool:
	if target_player == null or not is_instance_valid(target_player):
		target_player = null
		return false
	if target_player.state == Player.State.DEAD or target_player.health.is_protected() \
			or target_player.state == Player.State.FALLING:
		target_player = null
		return false
	return true


## Vrai si la cible ressource est encore valable (non détruite).
func has_resource() -> bool:
	if target_resource == null or not is_instance_valid(target_resource):
		target_resource = null
		return false
	if target_resource.is_dead:
		target_resource = null
		return false
	return true


func find_nearest_player(actor: Bot) -> Player:
	var best: Player = null
	var best_distance: float = SIGHT_RANGE
	for node: Node in actor.get_tree().get_nodes_in_group(Layers.GROUP_PLAYER):
		var other: Player = node as Player
		if other == null or other.state == Player.State.DEAD:
			continue
		# Ni un parachutiste ni un joueur encore protégé par son atterrissage.
		if other.state == Player.State.FALLING or other.health.is_protected():
			continue
		var distance: float = actor.global_position.distance_to(other.global_position)
		if distance < best_distance:
			best_distance = distance
			best = other
	return best


func find_nearest_resource(actor: Bot) -> InteractableResource:
	var best: InteractableResource = null
	var best_squared: float = GATHER_RANGE * GATHER_RANGE
	for node: Node in actor.get_tree().get_nodes_in_group(Layers.GROUP_RESOURCE):
		var resource: InteractableResource = node as InteractableResource
		if resource == null or resource.is_dead:
			continue
		var distance_squared: float = actor.global_position.distance_squared_to(resource.global_position)
		if distance_squared < best_squared:
			best_squared = distance_squared
			best = resource
	return best
