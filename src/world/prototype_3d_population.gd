class_name Prototype3DPopulation
extends RefCounted

## Création et comptage des ressources récoltables et des bots IA.
## Les ressources poussent hors du village bâti (le builder dit ce qui est libre)
## et les bots sont répartis en quatre camps aux coins de la carte.

const RESOURCE_COUNT: int = 96
const RTS_WOOD: int = 0
const RTS_STONE: int = 1
const RTS_FOOD: int = 2
const RTS_FISH: int = 3
const RTS_GOLD: int = 4
const CAMP_FACTOR: float = 0.6
const CAMP_SPREAD: float = 6.0
const SPAWN_TRIES: int = 24
## Taille des cases d'index spatial : au-delà de cette distance, chercher la
## ressource la plus proche dans une case voisine suffit.
const BUCKET_SIZE: float = 12.0

var world: Prototype3D = null
var builder: Prototype3DBuilder = null
var bots: Array[Prototype3DActor] = []
var resources: Array[Prototype3DResource] = []
var _buckets: Dictionary = {}


func setup(owner_world: Prototype3D, geometry: Prototype3DBuilder) -> void:
	world = owner_world
	builder = geometry


func spawn_resources() -> void:
	if GameState.is_bot_vs_bot():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + 202603
	# Madagascar: use generator-provided sites (random on land + fixed landmarks).
	if world.map_generator.is_madagascar():
		_spawn_resources_from_sites()
		return
	for index: int in RESOURCE_COUNT:
		var map_kind: int = _map_resource_kind(rng)
		var resource: Prototype3DResource = Prototype3DResource.new()
		world.add_child(resource)
		var kind: int = Prototype3DResource.Kind.TREE if map_kind == RTS_WOOD \
			else Prototype3DResource.Kind.ROCK
		resource.setup(world, kind)
		resource.position = _resource_position(rng, index)
		resources.append(resource)
		_bucket_add(resource)


func _spawn_resources_from_sites() -> void:
	for site: Dictionary in world.map_generator.resource_sites:
		var map_kind: int = int(site.get("kind", RTS_WOOD))
		var resource: Prototype3DResource = Prototype3DResource.new()
		world.add_child(resource)
		var kind: int = Prototype3DResource.Kind.TREE if map_kind == RTS_WOOD \
			else Prototype3DResource.Kind.ROCK
		resource.setup(world, kind)
		var point: Vector3 = site.get("position", Vector3.ZERO) as Vector3
		point.y = builder.sample_height(point)
		resource.position = point
		resources.append(resource)
		_bucket_add(resource)


## Deux ressources garanties près du départ, le reste semé au hasard dans la nature.
func _resource_position(rng: RandomNumberGenerator, index: int) -> Vector3:
	if index < 2:
		var fixed_point: Vector3 = Vector3(20.0, 0.0, 4.0) if index == 0 else Vector3(-18.0, 0.0, -6.0)
		fixed_point.y = builder.sample_height(fixed_point)
		return _clear_position(fixed_point, Vector3.RIGHT if index == 0 else Vector3.LEFT)
	var extent: float = builder.half_extent() - 2.0
	var point: Vector3 = _random_point(rng, extent)
	for _try: int in SPAWN_TRIES:
		if builder.is_free(point) and not world.is_water_at(point):
			return point
		point = _random_point(rng, extent)
	if world.is_water_at(point):
		point = Vector3.ZERO
		point.y = builder.sample_height(point)
	return point


func _map_resource_kind(rng: RandomNumberGenerator) -> int:
	var map_definition: Dictionary = RTSMapCatalog.definition(GameState.active_map)
	var values: Array[float] = [float(map_definition["wood"]),
		float(map_definition["stone"]), float(map_definition["food"]),
		float(map_definition["fish"]), float(map_definition["gold"])]
	var total: float = 0.0
	for weight: float in values:
		total += weight
	var selection: float = rng.randf() * total
	for kind: int in values.size():
		selection -= values[kind]
		if selection <= 0.0:
			return kind
	return RTS_WOOD


func _random_point(rng: RandomNumberGenerator, extent: float) -> Vector3:
	var point: Vector3 = Vector3(rng.randf_range(-extent, extent), 0.0, rng.randf_range(-extent, extent))
	point.y = builder.sample_height(point)
	return point


## Décale un point fixe vers l'extérieur jusqu'à trouver une tuile libre.
func _clear_position(preferred: Vector3, away: Vector3) -> Vector3:
	var point: Vector3 = preferred
	for _try: int in 30:
		if builder.is_free(point):
			break
		point += away * 2.0
	return point


func spawn_bots() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + 31337
	var count: int = clampi(GameState.bot_count, 2, 12)
	var camps: Array[Vector3] = _camps()
	if GameState.is_bot_vs_bot():
		count = GameState.bot_team_count * 2
		var starts: Array[Vector3] = world.map_generator.spawn_points
		var first_base: Vector3 = starts[0]
		var second_base: Vector3 = starts[1]
		camps = [first_base, second_base, first_base, second_base]
	if not GameState.is_bot_vs_bot():
		count = clampi(GameState.bot_count, 5, 10)
	for index: int in count:
		var bot: Prototype3DBot = Prototype3DBot.new()
		world.add_child(bot)
		var team: int = index % 2 if GameState.is_bot_vs_bot() else index + 1
		var camp_index: int = team if GameState.is_bot_vs_bot() else index % camps.size()
		var spawn: Vector3 = _camp_slot(camps[camp_index], rng)
		if world.map_generator.is_madagascar() and not world.map_generator.is_land_at(spawn.x, spawn.z):
			spawn = world.map_generator._find_land_near(spawn, 500.0)
		spawn.y = builder.sample_height(spawn) + 0.2
		_add_actor_collision(bot)
		var visual: Node3D = builder.build_actor_visual(bot, team, true)
		if GameState.is_bot_vs_bot():
			for mesh_node: Node in visual.find_children("*", "MeshInstance3D", true, false):
				(mesh_node as GeometryInstance3D).visibility_range_begin = 76.0
		bot.setup_bot(world, index + 1, spawn)
		var home: Vector3 = camps[camp_index]
		if world.map_generator.is_madagascar() and not world.map_generator.is_land_at(home.x, home.z):
			home = world.map_generator._find_land_near(home, 500.0)
		bot.home_position = home
		bot.global_position.y = builder.sample_height(bot.global_position) + 0.2
		bot.team_id = team if GameState.is_bot_vs_bot() else index + 1
		if GameState.is_bot_vs_bot():
			bot.add_to_group("rts_spectator_bot")
			bot.global_position.x = clampf(bot.global_position.x, -27.0, 27.0)
			bot.global_position.z = clampf(bot.global_position.z, -27.0, 27.0)
			bot.global_position.y = builder.sample_height(bot.global_position) + 0.2
			var team_colors: Array[Color] = [Color(0.12, 0.78, 1.0), Color(1.0, 0.24, 0.12)]
			for team_mesh_node: Node in visual.find_children("*", "MeshInstance3D", true, false):
				var team_mesh: MeshInstance3D = team_mesh_node as MeshInstance3D
				var team_material: StandardMaterial3D = StandardMaterial3D.new()
				team_material.albedo_color = team_colors[team % team_colors.size()]
				team_mesh.material_override = team_material
			var marker: RTSBotSpectatorMarker = RTSBotSpectatorMarker.new()
			marker.name = "SpectatorMarker"
			marker.setup(team)
			bot.add_child(marker)
		bot.eliminated.connect(world._on_actor_eliminated)
		bots.append(bot)
	

func _camp_slot(camp: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var angle: float = rng.randf_range(0.0, TAU)
	var radius: float = rng.randf_range(1.5, CAMP_SPREAD)
	return camp + Vector3(cos(angle), 0.2, sin(angle)) * radius


## Quatre camps ennemis aux coins de la carte : les objectifs à attaquer.
func _camps() -> Array[Vector3]:
	if GameState.is_bot_vs_bot():
		var starts: Array[Vector3] = world.map_generator.spawn_points
		return [starts[0], starts[1], starts[0], starts[1]]
	if world.map_generator.is_madagascar():
		# Camps on land, spread across the island.
		return [Vector3(-260.0, 0.0, -420.0), Vector3(220.0, 0.0, 520.0),
			Vector3(180.0, 0.0, -520.0), Vector3(-260.0, 0.0, 420.0)]
	var reach: float = builder.half_extent() * CAMP_FACTOR
	var out: Array[Vector3] = []
	for sign_x: float in [-1.0, 1.0]:
		for sign_z: float in [-1.0, 1.0]:
			out.append(Vector3(reach * sign_x, 0.0, reach * sign_z))
	return out


func _add_actor_collision(actor: CharacterBody3D) -> void:
	var collision: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.65
	collision.shape = capsule
	collision.position.y = 0.82
	actor.add_child(collision)


## Cherche la ressource la plus proche en ne visitant que les cases proches :
## avec six cents ressources, un balayage complet à chaque frame coûtait cher.
func nearest_resource(at: Vector3, reach: float) -> Prototype3DResource:
	var best: Prototype3DResource = null
	var best_squared: float = reach * reach
	var span: int = int(ceilf(reach / BUCKET_SIZE))
	var centre: Vector2i = _bucket_key(at)
	for dx: int in range(-span, span + 1):
		for dz: int in range(-span, span + 1):
			var key: Vector2i = centre + Vector2i(dx, dz)
			if not _buckets.has(key):
				continue
			for resource_variant: Variant in _buckets[key]:
				var resource: Prototype3DResource = resource_variant as Prototype3DResource
				if resource == null or not is_instance_valid(resource):
					continue
				var offset: Vector3 = resource.global_position - at
				offset.y = 0.0
				var squared: float = offset.length_squared()
				if squared < best_squared:
					best_squared = squared
					best = resource
	return best


func _bucket_key(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / BUCKET_SIZE), floori(at.z / BUCKET_SIZE))


func _bucket_add(resource: Prototype3DResource) -> void:
	var key: Vector2i = _bucket_key(resource.global_position)
	var cell: Array = _buckets.get(key, [])
	cell.append(resource)
	_buckets[key] = cell


func remove_resource(resource: Prototype3DResource) -> void:
	resources.erase(resource)
	var key: Vector2i = _bucket_key(resource.global_position)
	if _buckets.has(key):
		(_buckets[key] as Array).erase(resource)


func alive_count() -> int:
	var count: int = 0
	for actor: Prototype3DActor in bots:
		if is_instance_valid(actor) and actor.alive:
			count += 1
	return count
