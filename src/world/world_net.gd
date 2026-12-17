class_name WorldNet
extends RefCounted

## Logique réseau de la partie : démarrage selon le backend (solo, hôte ENet,
## client ENet, GD-Sync), tirs, arrivée et départ des pairs.
## Responsabilité unique : traduire une intention locale ou distante en appel local.

var _world: World = null


func setup(world: World) -> void:
	_world = world


func is_server() -> bool:
	if GameState.backend == GameState.Backend.ENET:
		return _world.multiplayer.is_server()
	return true


## Lance la phase de largage propre à chaque backend.
func begin_match() -> void:
	match GameState.backend:
		GameState.Backend.ENET:
			if _world.multiplayer.is_server():
				_world.spawn.spawn_plane()
				_world.spawn.ensure_player(1)
				_world.spawn.spawn_bots()
			else:
				_world.hud.call("set_status", "Attente de l'hôte...")
				_world.request_spawn.rpc_id(1)
		GameState.Backend.GDSYNC:
			_world.spawn.spawn_plane()
			instantiate_gdsync_player()
			_world.spawn.spawn_bots()
		_:
			_world.spawn.spawn_plane()
			_world.spawn.ensure_player(1)
			_world.spawn.spawn_bots()


## GD-Sync instancie le personnage sur tous les clients et distribue la propriété.
func instantiate_gdsync_player() -> void:
	var gd: Node = NetworkManager.gdsync_node()
	var peer_id: int = NetworkManager.local_id()
	if gd == null:
		_world.spawn.ensure_player(peer_id)
		return
	var player: Player = gd.multiplayer_instantiate(
		WorldFactory.PLAYER_SCENE, _world.entity_root) as Player
	_world.factory.prepare_player(player, peer_id, GameState.clan,
		_world.factory.player_name(peer_id))
	gd.set_gdsync_owner(player, gd.get_client_id())


## Tir local : le serveur le diffuse, le client le demande à l'hôte.
func request_projectile(origin: Vector2, dir: Vector2, damage: float, speed: float,
		range_value: float, from_bot: bool, shooter: Node) -> void:
	var peer_id: int = -1
	if shooter is Player:
		peer_id = (shooter as Player).peer_id
	var data: Dictionary = {
		"kind": "projectile",
		"pos": origin,
		"dir": dir,
		"damage": damage,
		"speed": speed,
		"range": range_value,
		"bot": from_bot,
		"peer": peer_id,
	}
	if GameState.backend == GameState.Backend.ENET:
		if _world.multiplayer.is_server():
			_world.spawner.spawn(data)
		else:
			_world.receive_projectile.rpc_id(1, data)
		return
	_world.entity_root.add_child(_world.factory.projectile(data))


func accept_spawn_request(peer_id: int) -> void:
	if not _world.multiplayer.is_server():
		return
	_world.spawn.ensure_player(peer_id)


func accept_projectile(data: Dictionary) -> void:
	if not _world.multiplayer.is_server():
		return
	_world.spawner.spawn(data)


func destroy_remote(net_id: int) -> void:
	var resource: InteractableResource = _world.resources.get(net_id)
	if resource == null or not is_instance_valid(resource):
		return
	_world.resources.erase(net_id)
	resource.queue_free()


func forget_peer(peer_id: int) -> void:
	var player: Player = _world.players.get(peer_id)
	if player == null or not is_instance_valid(player):
		return
	_world.players.erase(peer_id)
	player.queue_free()
