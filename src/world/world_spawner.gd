class_name WorldSpawner
extends RefCounted

## Mise en place des entités en début de partie : ressources, bots, avion, joueurs.
## Responsabilité unique : orchestrer les spawns et tenir les collections de la scène
## (`World.players`, `World.bots`, `World.resources`).

const RESOURCE_COUNT: int = 620
const MATCH_SIZE: int = 8
const ROCK_RATIO: float = 0.62
const BOT_MIN_DISTANCE: float = 300.0
const RESOURCE_MIN_DISTANCE: float = 44.0

var _world: World = null
var _factory: WorldFactory = null
var bot_spawn: BotSpawn = null


func setup(world: World, factory: WorldFactory) -> void:
	_world = world
	_factory = factory
	bot_spawn = BotSpawn.new()
	bot_spawn.setup(world, factory)


## Point d'entrée du MultiplayerSpawner : une donnée => un nœud.
func spawn_entity(data: Variant) -> Node:
	var dict: Dictionary = data as Dictionary
	var kind: String = String(dict.get("kind", ""))
	if kind == "player":
		return _factory.player(dict)
	if kind == "plane":
		return _factory.build_plane(dict)
	if kind == "bot":
		return _factory.bot(dict)
	if kind == "projectile":
		return _factory.projectile(dict)
	if kind == "resource":
		return _factory.resource(dict)
	return Node2D.new()


## Arbres et rochers répartis sur les terres (déterministe).
func build_resources() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + 20260101
	var positions: Array[Vector2] = _world.map.random_land_positions(
		RESOURCE_COUNT, rng, RESOURCE_MIN_DISTANCE)
	for index: int in positions.size():
		var kind: int = InteractableResource.Kind.TREE
		if rng.randf() > ROCK_RATIO:
			kind = InteractableResource.Kind.ROCK
		var resource: InteractableResource = _factory.resource({
			"res_kind": kind, "net_id": index, "pos": positions[index]})
		_world.resource_root.add_child(resource)
		_world.resources[index] = resource


## Bots IA : réglage du menu en solo, places libres en multijoueur (voir BotSpawn).
func spawn_bots() -> void:
	bot_spawn.spawn_all()


## Avion de largage : spawné par le serveur en ENet, localement sinon.
func spawn_plane() -> Node:
	var path: Dictionary = _world.map.plane_path()
	var data: Dictionary = {"kind": "plane", "pos": path["start"], "dir": path["direction"]}
	if GameState.backend == GameState.Backend.ENET:
		if not _world.multiplayer.is_server():
			return null
		return _world.spawner.spawn(data)
	var plane: DropPlane = _factory.build_plane(data)
	_world.entity_root.add_child(plane)
	return plane


## Objet posé par une capacité : tourelle ou mur, ajouté à la racine des entités.
func spawn_deployable(kind: int, caster: Player, spot: Vector2, facing: Vector2) -> Deployable:
	if _world == null or _world.entity_root == null or caster == null:
		return null
	var deployable: Deployable = Deployable.new()
	_world.entity_root.add_child(deployable)
	deployable.setup(kind, caster, spot, facing)
	return deployable


## Crée le personnage d'un pair s'il n'existe pas encore.
func ensure_player(peer_id: int) -> void:
	var existing: Player = _world.players.get(peer_id)
	if existing != null and is_instance_valid(existing):
		return
	var clan_id: int = GameState.clan
	if GameState.is_multiplayer():
		clan_id = NetworkManager.clan_for(peer_id)
	var data: Dictionary = {
		"kind": "player",
		"peer": peer_id,
		"clan": clan_id,
		"name": _factory.player_name(peer_id),
	}
	if GameState.backend == GameState.Backend.ENET:
		_world.spawner.spawn(data)
	else:
		_world.entity_root.add_child(_factory.player(data))


## Fait sauter les passagers restants quand l'avion termine son trajet.
func release_from_plane(plane_node: DropPlane) -> void:
	for player: Player in _world.players.values():
		if is_instance_valid(player) and player.state == Player.State.IN_PLANE \
				and player.drop.carried_plane == plane_node:
			player.jump()


## Ressource vivante la plus proche (utilisée par la récolte du joueur).
func find_nearest_resource(world_position: Vector2, radius: float) -> InteractableResource:
	var best: InteractableResource = null
	var best_distance: float = radius
	for node: Node in _world.get_tree().get_nodes_in_group(Layers.GROUP_RESOURCE):
		var resource: InteractableResource = node as InteractableResource
		if resource == null or resource.is_dead:
			continue
		var distance: float = world_position.distance_to(resource.global_position)
		if distance < best_distance:
			best_distance = distance
			best = resource
	return best
