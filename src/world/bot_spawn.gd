class_name BotSpawn
extends RefCounted

## Mise en place des bots IA : effectif (réglage du menu en solo, places libres en
## multijoueur), armes et positions, puis création selon le backend réseau.
## Responsabilité unique : remplir la partie de bots.

const MATCH_SIZE: int = 8
const BOT_MIN_DISTANCE: float = 300.0

var _world: World = null
var _factory: WorldFactory = null


func setup(world: World, factory: WorldFactory) -> void:
	_world = world
	_factory = factory


func spawn_all() -> void:
	var count: int = clampi(GameState.bot_count, 5, 10)
	if GameState.is_multiplayer():
		count = maxi(MATCH_SIZE - human_count(), 0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + 31337
	var positions: Array[Vector2] = _world.map.random_land_positions(count, rng, BOT_MIN_DISTANCE)
	var weapons: Array[int] = [Crafting.Weapon.FISTS, Crafting.Weapon.SPEAR, Crafting.Weapon.BOW]
	for index: int in count:
		_spawn(_bot_data(index, weapons, positions, rng))


func _bot_data(index: int, weapons: Array[int], positions: Array[Vector2],
		rng: RandomNumberGenerator) -> Dictionary:
	return {
		"kind": "bot",
		"index": index + 1,
		"weapon": weapons[index % weapons.size()],
		"pos": positions[index] if index < positions.size() else _world.map.map_size_px() * 0.5,
		"speed_scale": rng.randf_range(0.85, 1.05),
	}


## Un bot : par le spawner réseau quand il y en a un, ajouté localement sinon.
func _spawn(data: Dictionary) -> void:
	if GameState.backend == GameState.Backend.ENET:
		if _world.multiplayer.is_server():
			_world.spawner.spawn(data)
		return
	if GameState.backend == GameState.Backend.GDSYNC:
		var gd: Node = NetworkManager.gdsync_node()
		if gd != null:
			var instanced: Bot = gd.multiplayer_instantiate(WorldFactory.BOT_SCENE,
				_world.entity_root) as Bot
			_factory.prepare_bot(instanced, data)
			return
	var bot: Bot = _factory.bot(data)
	_world.entity_root.add_child(bot)


## Nombre de joueurs humains déjà présents (combler les places libres).
func human_count() -> int:
	var count: int = 0
	for node: Node in _world.get_tree().get_nodes_in_group(Layers.GROUP_PLAYER):
		var other: Player = node as Player
		if other != null and not other.is_bot:
			count += 1
	return count
