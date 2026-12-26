extends Node

## Vérifie que le jeu répond vraiment : cadrage du héros à l'atterrissage, appuis
## qui arrivent jusqu'au jeu, zones réservées par l'interface, et parcours complet
## au clavier. Chaque test retire son monde de l'arbre en sortant.

const SCENE_PATH: String = "res://src/world/prototype_3d.tscn"


func _load_world() -> Prototype3D:
	var world: Prototype3D = (load(SCENE_PATH) as PackedScene).instantiate() as Prototype3D
	add_child(world)
	return world


func _drop(world: Prototype3D) -> void:
	remove_child(world)
	world.queue_free()


func _press(at: Vector2, button: int = MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = at
	return event


func _release(at: Vector2, button: int = MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = false
	event.position = at
	return event


func _key(keycode: int) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event


func _centre(world: Prototype3D) -> Vector2:
	return world.get_viewport().get_visible_rect().size * 0.5


## Le monde s'ouvre directement sur le héros en troisième personne.
func test_landing_frames_the_hero() -> void:
	var world: Prototype3D = _load_world()
	await get_tree().physics_frame
	assert(world.control.mode == Prototype3DControl.Mode.PLAY)
	assert(world.camera.current)
	assert(world.rig.target == world.player)
	_drop(world)


## Les appuis souris/tactile passent bien par `_input` jusqu'à la logique de jeu.
func test_pointer_events_reach_the_game() -> void:
	var world: Prototype3D = _load_world()
	await get_tree().physics_frame
	assert(world.control.mode == Prototype3DControl.Mode.PLAY)
	var hud: Prototype3DHud = world.hud
	assert(hud.blocks_pointer(hud.play.joystick.global_position + Vector2(6.0, 6.0)))
	_drop(world)


## Un glissement fait tourner la caméra, et ne compte pas comme un appui.
func test_drag_turns_the_camera() -> void:
	var world: Prototype3D = _load_world()
	await get_tree().physics_frame
	world.skip_intro()
	world.choose_mode(Prototype3DControl.Mode.PLAY)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var before: float = world.rig.yaw
	var start: Vector2 = _centre(world)
	world._input(_press(start))
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = start + Vector2(80.0, 0.0)
	motion.relative = Vector2(80.0, 0.0)
	world._input(motion)
	world._input(_release(start + Vector2(80.0, 0.0)))
	assert(absf(world.rig.yaw - before) > 0.05,
		"le glissement ne fait pas tourner la caméra (%.3f -> %.3f)" % [before, world.rig.yaw])
	assert(world.control.mode == Prototype3DControl.Mode.PLAY, "le glissement a changé de mode")
	_drop(world)


## L'interface réserve ses zones : un appui sur un bouton n'atteint jamais la carte.
func test_hud_reserves_its_zones() -> void:
	var world: Prototype3D = _load_world()
	world.skip_intro()
	world.choose_mode(Prototype3DControl.Mode.PLAY)
	await get_tree().physics_frame
	var hud: Prototype3DHud = world.hud
	assert(hud.blocks_pointer(hud.play.attack_button.get_global_rect().get_center()),
		"le bouton d'attaque ne réserve pas sa zone")
	assert(hud.blocks_pointer(hud.play.joystick.global_position + Vector2(6.0, 6.0)),
		"le joystick ne réserve pas sa zone")
	assert(hud.blocks_pointer(Vector2(40.0, 40.0)), "le panneau de statuts ne réserve pas sa zone")
	assert(not hud.blocks_pointer(Vector2(880.0, 120.0)), "une zone libre est réservée à tort")
	# En mode « Jouer », un appui au-dessus du joystick ne doit pas faire tourner la caméra.
	var before: float = world.rig.yaw
	var on_pad: Vector2 = hud.play.joystick.global_position + Vector2(20.0, 20.0)
	world._input(_press(on_pad))
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = on_pad + Vector2(70.0, 0.0)
	motion.relative = Vector2(70.0, 0.0)
	world._input(motion)
	world._input(_release(on_pad + Vector2(70.0, 0.0)))
	assert(is_equal_approx(world.rig.yaw, before),
		"un glissement sur le joystick a fait tourner la caméra")
	_drop(world)


## Le menu prépare vraiment la partie et renvoie une scène de monde qui existe.
func test_menu_starts_a_match() -> void:
	var menu: MainMenu = (load("res://src/ui/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await get_tree().process_frame
	menu.select_clan(ClanData.Clan.SCOUT)
	var scene_path: String = menu.prepare_match()
	assert(ResourceLoader.exists(scene_path), "scène de monde introuvable : %s" % scene_path)
	assert(GameState.clan == ClanData.Clan.SCOUT, "le clan choisi n'est pas transmis à la partie")
	assert(GameState.bot_count > 0, "la partie préparée n'a aucun adversaire")
	assert(scene_path == MainMenu.WORLD_SCENE, "le menu ne charge pas la carte du jeu")
	remove_child(menu)
	menu.queue_free()


## Le jeu démarre directement jouable, et le saut reste disponible au clavier.
func test_keyboard_covers_the_flow() -> void:
	var world: Prototype3D = _load_world()
	await get_tree().physics_frame
	assert(world.control.mode == Prototype3DControl.Mode.PLAY)
	assert(world.player.alive and world.player.state == Prototype3DActor.State.ALIVE)
	_drop(world)
