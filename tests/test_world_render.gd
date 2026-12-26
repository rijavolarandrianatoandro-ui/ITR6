extends Node

const WORLD_SCENE: PackedScene = preload("res://src/world/prototype_3d.tscn")


func test_world_has_renderable_land_and_player_avatar() -> void:
	GameState.start_solo(ClanData.Clan.WARRIOR, 6, RTSMapCatalog.AUTO_MAP)
	var world: Prototype3D = WORLD_SCENE.instantiate() as Prototype3D
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var chunks: Array[Node] = get_tree().get_nodes_in_group("streamed_world_chunk")
	assert(not chunks.is_empty(), "Au moins un chunk de terrain doit être streamé.")
	var chunk: RTSWorldChunk = world.get_node_or_null("Chunk_0_0") as RTSWorldChunk
	assert(chunk != null, "Le chunk streamé doit utiliser RTSWorldChunk.")
	var terrain: Prototype3DTerrainChunk = chunk.get_node_or_null("Terrain") as Prototype3DTerrainChunk
	assert(terrain != null and terrain._lod_nodes.size() == 3, "Le terrain chunk doit avoir ses trois LOD.")
	assert(terrain._lod_nodes[0].mesh != null and terrain._lod_nodes[0].mesh.get_surface_count() > 0,
		"Le LOD proche doit avoir une surface rendable.")
	var collision: CollisionShape3D = terrain.get_node_or_null("TerrainBody/TerrainCollision") as CollisionShape3D
	assert(collision != null and collision.shape is ConcavePolygonShape3D,
		"La collision statique doit reprendre les triangles du mesh de terrain proche.")
	assert((collision.shape as ConcavePolygonShape3D).get_faces().size() > 1000,
		"La collision du terrain doit contenir le relief détaillé du chunk.")
	assert((collision.shape as ConcavePolygonShape3D).backface_collision,
		"Le terrain doit bloquer le CharacterBody même si l'ordre des faces change.")
	var visual: Node3D = world.player.get_node_or_null("BodyVisual") as Node3D
	assert(visual != null and visual.get_child_count() > 0, "L'avatar du joueur doit être instancié.")
	assert(visual.name == "BodyVisual", "Le modèle Toamasina doit être configuré comme visuel du joueur.")
	world.queue_free()
