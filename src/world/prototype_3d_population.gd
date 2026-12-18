class_name Prototype3DPopulation
extends RefCounted

## Création et comptage des ressources récoltables et des bots IA.

const RESOURCE_COUNT: int = 620

var world: Prototype3D = null
var builder: Prototype3DBuilder = null
var bots: Array[Prototype3DActor] = []
var resources: Array[Prototype3DResource] = []


func setup(owner_world: Prototype3D, geometry: Prototype3DBuilder) -> void:
	world = owner_world
	builder = geometry


func spawn_resources() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + 202603
	for index: int in RESOURCE_COUNT:
		var resource: Prototype3DResource = Prototype3DResource.new()
		world.add_child(resource)
		var kind: int = Prototype3DResource.Kind.TREE if rng.randf() < 0.62 \
			else Prototype3DResource.Kind.ROCK
		resource.setup(world, kind)
		resource.position = _resource_position(rng, index)
		resources.append(resource)


func _resource_position(rng: RandomNumberGenerator, index: int) -> Vector3:
	if index == 0:
		return Vector3(2.0, 0.0, 0.0)
	if index == 1:
		return Vector3(-3.0, 0.0, 1.0)
	var point: Vector3 = Vector3(rng.randf_range(-21.0, 21.0), 0.0, rng.randf_range(-21.0, 21.0))
	if point.length() < 4.0:
		point.x += 8.0
	return point


func spawn_bots() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + 31337
	var count: int = clampi(GameState.bot_count, 5, 10)
	for index: int in count:
		var bot: Prototype3DBot = Prototype3DBot.new()
		world.add_child(bot)
		var angle: float = TAU * float(index) / float(count)
		var spawn: Vector3 = Vector3(cos(angle), 0.2, sin(angle)) * rng.randf_range(19.0, 22.0)
		_add_actor_collision(bot)
		builder.build_actor_visual(bot, index % 3, true)
		bot.setup_bot(world, index + 1, spawn)
		bot.eliminated.connect(world._on_actor_eliminated)
		bots.append(bot)


func _add_actor_collision(actor: CharacterBody3D) -> void:
	var collision: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.65
	collision.shape = capsule
	collision.position.y = 0.82
	actor.add_child(collision)


func nearest_resource(at: Vector3, reach: float) -> Prototype3DResource:
	var best: Prototype3DResource = null
	var best_distance: float = reach
	for resource: Prototype3DResource in resources:
		if not is_instance_valid(resource):
			continue
		var offset: Vector3 = resource.global_position - at
		offset.y = 0.0
		if offset.length() < best_distance:
			best_distance = offset.length()
			best = resource
	return best


func remove_resource(resource: Prototype3DResource) -> void:
	resources.erase(resource)


func alive_count() -> int:
	var count: int = 0
	for actor: Prototype3DActor in bots:
		if is_instance_valid(actor) and actor.alive:
			count += 1
	return count
