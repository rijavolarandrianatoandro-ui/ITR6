extends Node

const MAP_CATALOG_SCRIPT: Script = preload("res://src/core/rts_map_catalog.gd")
const MAP_GENERATOR_SCRIPT: Script = preload("res://src/core/rts_map_generator.gd")
const PATHFINDER_SCRIPT: Script = preload("res://src/player/rts_bot_pathfinder.gd")
const WORLD_SCENE: PackedScene = preload("res://src/world/prototype_3d.tscn")


func test_all_map_profiles_generate_seeded_sites() -> void:
	for map_id: int in MAP_CATALOG_SCRIPT.COUNT:
		var first: RTSMapGenerator = MAP_GENERATOR_SCRIPT.new()
		first.generate(map_id, 445566)
		var second: RTSMapGenerator = MAP_GENERATOR_SCRIPT.new()
		second.generate(map_id, 445566)
		assert(first.resource_sites.size() > 0)
		assert(first.spawn_points.size() == 4)
		assert(first.height_grid.size() == MAP_GENERATOR_SCRIPT.MAP_SIZE * MAP_GENERATOR_SCRIPT.MAP_SIZE)
		assert(first.resource_sites == second.resource_sites)


func test_astar_path_detours_around_solid_cells() -> void:
	var pathfinder: RTSBotPathfinder = PATHFINDER_SCRIPT.new()
	pathfinder.setup(null, null)
	for z: int in PATHFINDER_SCRIPT.GRID_SIZE:
		if z != 36:
			pathfinder.set_walkable(Vector2i(18, z), false)
	var path: PackedVector3Array = pathfinder.find_path(Vector3(-20.0, 0.0, 0.0), Vector3(20.0, 0.0, 0.0))
	assert(not path.is_empty())
	assert(path.size() >= 2)
	for point: Vector3 in path:
		assert(not pathfinder.grid.is_point_solid(pathfinder.world_to_cell(point)))


func test_bot_vs_bot_initializes_without_player_intro() -> void:
	GameState.start_bot_vs_bot(3, 4)
	var world: Prototype3D = WORLD_SCENE.instantiate() as Prototype3D
	add_child(world)
	await get_tree().physics_frame
	assert(GameState.is_bot_vs_bot())
	assert(world.control.mode == Prototype3DControl.Mode.GOD)
	assert(world.population.bots.size() == 6)
	assert(world.get_node_or_null("Plane") == null)
	assert(world.hud.hint_label.text == "Échap : retour au menu")
	world.queue_free()
	GameState.start_solo(ClanData.Clan.WARRIOR, 6, RTSMapCatalog.AUTO_MAP)
