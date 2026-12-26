extends Node

const WORLD_SCENE: PackedScene = preload("res://src/world/prototype_3d.tscn")

func _world() -> Prototype3D:
	var world: Prototype3D = WORLD_SCENE.instantiate() as Prototype3D
	add_child(world)
	await get_tree().physics_frame
	return world

func test_game_starts_directly_in_play_without_plane() -> void:
	GameState.start_solo(ClanData.Clan.WARRIOR, 6, RTSMapCatalog.AUTO_MAP)
	var world: Prototype3D = await _world()
	assert(world.is_playing(), "La partie doit démarrer directement en mode Jouer.")
	assert(world.player.state == Prototype3DActor.State.ALIVE)
	assert(world.get_node_or_null("Plane") == null, "Aucun avion ne doit être créé au lancement.")
	world.queue_free()
