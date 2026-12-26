class_name Prototype3D
extends Node3D

## Monde 3D : lancement direct en contrôle du héros (la sélection de mode reviendra plus tard).

## Distance de la vue d'ensemble à l'atterrissage : assez près pour voir le héros
## et le toucher du doigt (l'altitude du largage le rendait invisible).
const LANDING_DISTANCE: float = 26.0

@onready var player: Prototype3DActor = $Player
@onready var camera: Camera3D = $Camera3D

var builder: Prototype3DBuilder = Prototype3DBuilder.new()
var population: Prototype3DPopulation = Prototype3DPopulation.new()
var effects: Prototype3DEffects = Prototype3DEffects.new()
var god: Prototype3DGodCamera = Prototype3DGodCamera.new()
var rig: Prototype3DCamera = Prototype3DCamera.new()
var marker: Prototype3DMarker = Prototype3DMarker.new()
var control: Prototype3DControl = Prototype3DControl.new()
var intro: Prototype3DIntro = Prototype3DIntro.new()
var hud: Prototype3DHud = null

var _ended: bool = false
var _rotating: bool = false
var map_generator: RTSMapGenerator = RTSMapGenerator.new()
var _spectator: RTSBotSpectator = null


func _ready() -> void:
	_initialize_match()


func _initialize_match() -> void:
	map_generator.generate(GameState.active_map, GameState.match_seed)
	Prototype3DSky.configure(self)
	builder.build(self, player)
	player.configure(self, GameState.clan)
	player.progress = PlayerProgress.new()
	player.eliminated.connect(_on_actor_eliminated)
	effects.setup(self)
	marker.setup(self)
	god.setup(camera, builder.world_half_extent())
	rig.setup(camera, player)
	control.setup(self, player)
	population.setup(self, builder)
	population.spawn_resources()
	population.spawn_bots()
	hud = Prototype3DHud.new()
	add_child(hud)
	hud.setup(self, player)
	if GameState.is_bot_vs_bot():
		control.set_mode(Prototype3DControl.Mode.GOD)
		_spectator = RTSBotSpectator.new()
		add_child(_spectator)
		_spectator.setup(self)
	else:
		player.state = Prototype3DActor.State.ALIVE
		player.protected = 6.0
		var spawn: Vector3 = builder.find_solid_spawn(Vector3(-50.0, 0.0, -50.0))
		player.global_position = spawn + Vector3.UP * 0.2
		var showcase: Node3D = get_node_or_null("CharacterShowcase") as Node3D
		if showcase != null:
			showcase.global_position = player.global_position
		var male_actor: Node3D = get_node_or_null("MaleVillageActor") as Node3D
		if male_actor != null:
			var male_spawn: Vector3 = player.global_position + Vector3(2.0, 0.0, 1.5)
			male_spawn.y = builder.sample_height(male_spawn)
			male_actor.global_position = male_spawn
		god.frame(player.global_position, LANDING_DISTANCE)
		intro.finished = true
		control.set_mode(Prototype3DControl.Mode.PLAY)
		rig.activate()
		rig.snap()
	hud.on_mode_changed(control.mode)


func _physics_process(delta: float) -> void:
	if hud == null:
		return
	marker.tick(delta)
	_update_camera(delta)
	# L'eau soutient les acteurs à sa surface; les chutes hors carte les replacent sur le relief.
	if player.alive and is_water_at(player.global_position):
		var water_height: float = _water_height_at(player.global_position)
		if player.global_position.y < water_height + 0.9:
			player.velocity.y = maxf(player.velocity.y, 0.0)
			player.global_position.y = water_height + 0.9
	if player.alive and not is_water_at(player.global_position):
		var ground_height: float = builder.sample_height(player.global_position)
		if player.state == Prototype3DActor.State.ALIVE and player.global_position.y < ground_height - 6.0:
			player.global_position.y = ground_height + 1.1
			player.velocity = Vector3.ZERO
	var showcase: Node3D = get_node_or_null("CharacterShowcase") as Node3D
	if showcase != null:
		for model_node: Node in showcase.get_children():
			if model_node is Node3D:
				var controller: Prototype3DAnimationController = (model_node as Node3D).get_meta("animation_controller", null) as Prototype3DAnimationController
				if controller != null:
					controller.tick(delta, false, false)
	var male_actor: Node3D = get_node_or_null("MaleVillageActor") as Node3D
	if male_actor != null:
		var male_controller: Prototype3DAnimationController = male_actor.get_meta("animation_controller", null) as Prototype3DAnimationController
		if male_controller != null:
			male_controller.tick(delta, false, false)
	for bot: Prototype3DActor in population.bots:
		if not is_instance_valid(bot) or not bot.alive:
			continue
		if is_water_at(bot.global_position):
			var bot_water_height: float = _water_height_at(bot.global_position)
			if bot.global_position.y < bot_water_height + 0.9:
				bot.velocity.y = maxf(bot.velocity.y, 0.0)
				bot.global_position.y = bot_water_height + 0.9
		else:
			var bot_ground_height: float = builder.sample_height(bot.global_position)
			if bot.state == Prototype3DActor.State.ALIVE and bot.global_position.y < bot_ground_height - 6.0:
				bot.global_position.y = bot_ground_height + 1.1
				bot.velocity = Vector3.ZERO


## Les entrées sont écoutées ici, avant l'interface : un contrôle qui recouvrirait
## l'écran ne peut donc plus avaler un appui destiné au jeu. Les zones de
## l'interface restent réservées (le contrôle refuse un appui qui les touche).
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_mouse_button(event)
	elif event is InputEventMouseMotion:
		_mouse_motion(event)
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			control.pointer_pressed(touch.position, touch.index)
		else:
			control.pointer_released(touch.position, touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		control.pointer_moved(drag.position, drag.index)
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo:
			_key_pressed(key.keycode)
	elif event.is_action_pressed("restart_match"):
		get_tree().reload_current_scene()


func _mouse_button(button: InputEventMouseButton) -> void:
	if button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			control.pointer_pressed(button.position, Prototype3DControl.MOUSE_POINTER_ID)
		else:
			control.pointer_released(button.position, Prototype3DControl.MOUSE_POINTER_ID)
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		_rotating = button.pressed
	elif button.pressed:
		_wheel(button.button_index)


func _mouse_motion(motion: InputEventMouseMotion) -> void:
	if _rotating:
		control.look(motion.relative)
	else:
		control.pointer_moved(motion.position, Prototype3DControl.MOUSE_POINTER_ID)


## Raccourcis clavier : tout le parcours se joue aussi sans tactile (bonus PC),
## ce qui permet de vérifier chaque étape sans dépendre de l'interface.
func _key_pressed(keycode: int) -> void:
	if GameState.is_bot_vs_bot() and keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")
		return
	match control.mode:
		Prototype3DControl.Mode.GOD:
			_god_key(keycode)
		Prototype3DControl.Mode.TAP:
			if keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				choose_mode(Prototype3DControl.Mode.PLAY)
			elif keycode == KEY_ESCAPE:
				back_to_god()
		Prototype3DControl.Mode.PLAY:
			if keycode in [KEY_ESCAPE, KEY_X]:
				back_to_god()
			elif keycode == KEY_SPACE:
				player.jump_requested = true


## Vue d'ensemble : le premier appui choisit le héros, ensuite 1 = « Controler »
## et 2 (ou Entrée) = « Jouer », comme les deux boutons de l'interface.
func _god_key(keycode: int) -> void:
	if keycode == KEY_ESCAPE:
		control.deselect()
		return
	if not keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_1, KEY_2, KEY_F]:
		return
	if not control.selected:
		control.select()
		god.focus(player.global_position)
		return
	if keycode == KEY_1:
		choose_mode(Prototype3DControl.Mode.TAP)
	elif keycode == KEY_2 or keycode == KEY_ENTER or keycode == KEY_KP_ENTER:
		choose_mode(Prototype3DControl.Mode.PLAY)


## Entre dans une façon de jouer : même chemin pour les boutons, le clavier et les tests.
func choose_mode(mode: int) -> void:
	if hud != null:
		hud.hide_selection()
	set_mode(mode)


## Retour à la vue d'ensemble avec le héros toujours choisi (Échap) : les deux
## boutons réapparaissent, donc 1 et 2 restent immédiatement disponibles.
func back_to_god() -> void:
	choose_mode(Prototype3DControl.Mode.GOD)
	control.select()
	focus_controlled_hero()


## Change de façon de jouer : le HUD, la caméra et le héros s'y adaptent.
func set_mode(mode: int) -> void:
	var previous: int = control.mode
	control.set_mode(mode)
	if mode == Prototype3DControl.Mode.PLAY:
		rig.activate()
		rig.snap()
	else:
		god.activate()
		# En quittant "Jouer"/"Contrôler", recentrer la vue Dieu sur le héros joué.
		if previous == Prototype3DControl.Mode.PLAY or previous == Prototype3DControl.Mode.TAP:
			focus_controlled_hero()
	if hud != null:
		hud.on_mode_changed(mode)


## Compatibilité : aucun avion n'est instancié; place le héros au sol et lance Jouer.
func skip_intro() -> void:
	player.state = Prototype3DActor.State.ALIVE
	player.protected = maxf(player.protected, 1.0)
	player.global_position = Vector3(6.0, builder.sample_height(Vector3(6.0, 0.0, 6.0)) + 0.2, 6.0)
	player.velocity = Vector3.ZERO
	if not is_playing():
		set_mode(Prototype3DControl.Mode.PLAY)


func is_playing() -> bool:
	return control.mode == Prototype3DControl.Mode.PLAY


## Axe horizontal de la caméra active : direction de visée du héros en « Jouer ».
func camera_forward() -> Vector3:
	return rig.forward()


func add_camera_shake(strength: float) -> void:
	if is_playing():
		rig.add_shake(strength)
	else:
		god.add_shake(strength)


func nearest_resource(at: Vector3, reach: float) -> Prototype3DResource:
	return population.nearest_resource(at, reach)


func remove_resource(resource: Prototype3DResource) -> void:
	population.remove_resource(resource)


func fire_projectile(source: Prototype3DActor, direction: Vector3, damage: float,
		speed: float, reach: float) -> void:
	var projectile: Prototype3DProjectile = Prototype3DProjectile.new()
	add_child(projectile)
	projectile.setup(source, direction, damage, speed, reach)


func spawn_deployable(source: Prototype3DActor, kind: int) -> void:
	var object: Prototype3DDeployable = Prototype3DDeployable.new()
	object.setup(self, source, Prototype3DDeployable.Kind.WALL \
		if kind == PlayerAbility.Kind.WALL else Prototype3DDeployable.Kind.TURRET)
	add_child(object)


func bots_alive() -> int:
	return population.alive_count()


func is_bot_vs_bot() -> bool:
	return GameState.is_bot_vs_bot()


func resource_placement_kind(rng: RandomNumberGenerator) -> int:
	var definition: Dictionary = RTSMapCatalog.definition(GameState.active_map)
	var weights: Array[float] = [float(definition["wood"]), float(definition["stone"]),
		float(definition["food"]), float(definition["fish"]), float(definition["gold"])]
	var total: float = 0.0
	for weight: float in weights:
		total += weight
	var value: float = rng.randf() * total
	for kind: int in weights.size():
		value -= weights[kind]
		if value <= 0.0:
			return kind
	return 0


func is_water_at(world_point: Vector3) -> bool:
	return map_generator.is_water_at(world_point.x, world_point.z)


func _water_height_at(_world_point: Vector3) -> float:
	return map_generator.SEA_LEVEL


func bots_allied(first: Prototype3DActor, second: Prototype3DActor) -> bool:
	return first != null and second != null and first.team_id >= 0 and first.team_id == second.team_id


func actor_eliminated(actor: Prototype3DActor, killer: Node) -> void:
	if GameState.is_bot_vs_bot():
		var living_teams: Dictionary = {}
		for bot: Prototype3DActor in population.bots:
			if is_instance_valid(bot) and bot.alive:
				living_teams[bot.team_id] = true
		if living_teams.size() <= 1:
			_ended = true
	if killer is Prototype3DActor and killer != player:
		(killer as Prototype3DActor).gain_xp(PlayerProgress.XP_ELIMINATION)
	if actor == player:
		_ended = true
	elif bots_alive() <= 0 and not _ended:
		_ended = true


## Zone occupée par les commandes tactiles : elle ne doit pas faire tourner la caméra.
func blocks_pointer(at: Vector2) -> bool:
	return hud != null and hud.blocks_pointer(at)


func _update_camera(delta: float) -> void:
	if is_playing():
		_update_play_culling()
	match control.mode:
		Prototype3DControl.Mode.PLAY:
			rig.update(delta)
		_:
			god.update(delta)
	if control.mode != Prototype3DControl.Mode.PLAY:
		var streamer: Node = get_node_or_null("WorldStreamer")
		if streamer != null and streamer.has_method("update_focus"):
			streamer.call("update_focus", god.get_focus_position())


func _update_play_culling() -> void:
	if is_instance_valid(player) and is_instance_valid(get_node_or_null("WorldStreamer")):
		var streamer: Node = get_node("WorldStreamer")
		if streamer.has_method("update_focus"):
			streamer.call("update_focus", player.global_position)
	if camera == null or not is_instance_valid(camera):
		return
	if has_node("WorldStreamer"):
		var streamer: Node = get_node("WorldStreamer")
		if streamer.has_method("update_camera"):
			streamer.call("update_camera", camera)


func _wheel(button_index: int) -> void:
	if button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom(0.9)
	elif button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom(1.1)


func _zoom(factor: float) -> void:
	if is_playing():
		rig.zoom(factor)
	else:
		god.zoom(factor)

## Zoom via boutons d'interface (le molette reste supporté aussi).
func zoom_in() -> void:
	_zoom(0.9)

func zoom_out() -> void:
	_zoom(1.1)


func focus_controlled_hero() -> void:
	var target: Prototype3DActor = control.hero if control != null else player
	if target == null or not is_instance_valid(target):
		target = player
	if target != null and is_instance_valid(target):
		god.focus(target.global_position)


func _on_landed(at: Vector3) -> void:
	god.frame(at, LANDING_DISTANCE)
	set_mode(Prototype3DControl.Mode.GOD)
	marker.flash(at)
	effects.pulse(at, Color(0.85, 0.95, 1.0), 2.6)
	effects.popup(at, "TON PERSONNAGE", Color(0.95, 0.98, 1.0))


func _on_actor_eliminated(actor: Prototype3DActor) -> void:
	if actor.is_bot:
		actor.set_physics_process(false)
		actor.set_process(false)
		get_tree().create_timer(0.7).timeout.connect(actor.queue_free)
	elif actor == player:
		# Élimination du joueur : retour automatique au salon principal.
		call_deferred("_return_to_lobby")


func _return_to_lobby() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")
