extends Node

const STREAMER_SCRIPT: Script = preload("res://src/world/rts_world_streamer.gd")
const BUILDER_SCRIPT: Script = preload("res://src/world/prototype_3d_builder.gd")
const POPULATION_SCRIPT: Script = preload("res://src/world/prototype_3d_population.gd")
const WORLD_SCENE: PackedScene = preload("res://src/world/prototype_3d.tscn")


func test_large_world_dimensions_and_chunks() -> void:
	assert(BUILDER_SCRIPT.GRID_SIZE * BUILDER_SCRIPT.TILE_SIZE >= 300.0)
	assert(BUILDER_SCRIPT.WORLD_HALF_EXTENT >= 2000.0, "Le monde doit dépasser la grille de combat historique.")
	assert(STREAMER_SCRIPT.CHUNK_SIZE >= 64.0)
	assert(STREAMER_SCRIPT.LOAD_RADIUS >= 1)


func test_imported_map_is_used_as_streamed_terrain_source() -> void:
	var data: GlbTerrainData = GlbTerrainData.new()
	assert(data.load_map(), "map.glb doit pouvoir être importé comme terrain.")
	assert(data.contains_world_point(0.0, 0.0), "La carte GLB doit couvrir le point de départ.")
	assert(data.sample_height(0.0, 0.0) > 0.0, "La hauteur du sol doit provenir de map.glb.")
	var chunk_mesh: ArrayMesh = data.build_chunk(Vector2i.ZERO, 128.0, 8.0)
	assert(chunk_mesh.get_faces().size() > 0, "Les chunks LOD doivent construire un mesh à partir de map.glb.")


func test_seeded_height_field_is_continuous_across_old_map_edge() -> void:
	var map_a: RTSMapGenerator = RTSMapGenerator.new()
	map_a.generate(0, 918273)
	var map_b: RTSMapGenerator = RTSMapGenerator.new()
	map_b.generate(0, 918273)
	var edge_left: float = map_a.sample_world_height(159.9, 23.0)
	var edge_right: float = map_a.sample_world_height(160.1, 23.0)
	var extension_a: float = map_a.sample_world_height(840.0, -520.0)
	var extension_b: float = map_b.sample_world_height(840.0, -520.0)
	assert(absf(edge_left - edge_right) < 0.1, "Le relief doit être continu au raccord noyau/monde.")
	assert(is_finite(extension_a) and is_equal_approx(extension_a, extension_b),
		"Le terrain extérieur doit rester déterministe à seed égale.")
	assert(extension_a > -0.8, "Le relief extérieur doit émerger au-dessus de l'océan.")


func test_world_bounds_are_reasonable_for_grounded_players() -> void:
	var world: Prototype3D = WORLD_SCENE.instantiate() as Prototype3D
	add_child(world)
	await get_tree().process_frame
	assert(world.player.global_position.x < 100.0 and world.player.global_position.z < 100.0)
	assert(world.player.global_position.y > -1.0)
	assert(world.god._limit >= 2000.0, "La caméra Dieu doit pouvoir explorer toute l'étendue streamée.")
	world.queue_free()


func test_camera_pan_streams_far_chunks_and_keeps_player_grounded() -> void:
	GameState.start_solo(ClanData.Clan.WARRIOR, 6, RTSMapCatalog.AUTO_MAP)
	var world: Prototype3D = WORLD_SCENE.instantiate() as Prototype3D
	add_child(world)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var streamer: RTSWorldStreamer = world.get_node("WorldStreamer") as RTSWorldStreamer
	streamer.update_focus(Vector3(1000.0, 0.0, 1000.0))
	assert(world.get_node_or_null("Chunk_8_8") != null,
		"Le pan de caméra doit streamer la nouvelle zone du monde.")
	assert(world.get_node_or_null("Chunk_0_0") != null,
		"Le chunk sous le joueur doit rester chargé pendant un pan.")
	await get_tree().process_frame
	await get_tree().physics_frame
	var player_chunk: RTSWorldChunk = world.get_node("Chunk_0_0") as RTSWorldChunk
	var terrain: Prototype3DTerrainChunk = player_chunk.get_node("Terrain") as Prototype3DTerrainChunk
	var collider: CollisionShape3D = terrain.get_node("TerrainBody/TerrainCollision") as CollisionShape3D
	assert(not collider.disabled, "Le collider du joueur ne doit pas être désactivé par le pan caméra.")
	world.queue_free()
	GameState.start_solo(ClanData.Clan.WARRIOR, 6, RTSMapCatalog.AUTO_MAP)


func test_actor_models_and_bot_count() -> void:
	GameState.start_bot_vs_bot(2, 0)
	var world: Prototype3D = WORLD_SCENE.instantiate() as Prototype3D
	add_child(world)
	await get_tree().physics_frame
	assert(world.population.bots.size() == 4)
	assert(world.population.resources.is_empty())
	for bot: Prototype3DActor in world.population.bots:
		assert(bot.get_node_or_null("BodyVisual") != null)
		assert(bot.get_node_or_null("SpectatorMarker") != null)
	assert(world.get_node_or_null("WorldStreamer") != null)
	world.queue_free()
	GameState.start_solo(ClanData.Clan.WARRIOR, 6, RTSMapCatalog.AUTO_MAP)
