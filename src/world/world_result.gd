class_name WorldResult
extends RefCounted

## Fin de partie : le dernier survivant gagne. Le contrôle démarre seulement une fois
## la partie lancée et jamais dans les premières secondes (le temps que tout arrive).
## Responsabilité unique : surveiller les survivants et prévenir le HUD une fois.

const MIN_MATCH_TIME: float = 40.0

var done: bool = false

var _world: World = null
var _elapsed: float = 0.0


func setup(world: World) -> void:
	_world = world


func tick(delta: float) -> void:
	_elapsed += delta
	if done or _world == null or _elapsed < MIN_MATCH_TIME:
		return
	var player: Player = _world.local_player
	if player == null:
		return
	if player.state == Player.State.IN_PLANE or player.state == Player.State.FALLING:
		return
	if player.state == Player.State.DEAD:
		done = true
		return
	if _has_living_adversary(player):
		return
	done = true
	_world.hud.call("show_victory", player)


## Vrai s'il reste au moins un adversaire en vie (bot ou autre joueur).
func _has_living_adversary(player: Player) -> bool:
	for node: Node in _world.get_tree().get_nodes_in_group(Layers.GROUP_DAMAGEABLE):
		var other: Player = node as Player
		if other == null or other == player:
			continue
		if other.state == Player.State.ALIVE:
			return true
	return false
