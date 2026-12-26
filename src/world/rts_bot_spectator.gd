class_name RTSBotSpectator
extends Node

## Caméra de spectateur RTS : suit le combat et affiche un décompte de bots.

var world: Prototype3D = null
var camera: Camera3D = null
var elapsed: float = 0.0
var focus: Vector3 = Vector3.ZERO
var angle: float = 0.0


func setup(owner_world: Prototype3D) -> void:
	world = owner_world
	camera = world.camera
	world.intro.finished = true
	world.god.distance = 72.0
	world.god.set_distance(72.0)
	world.god.snap(Vector3.ZERO)
	world.god.activate()
	world.hud.set_spectator_mode(true)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")


func _process(delta: float) -> void:
	if world == null or camera == null:
		return
	elapsed += delta
	var center: Vector3 = Vector3.ZERO
	var count: int = 0
	for bot: Prototype3DActor in world.population.bots:
		if is_instance_valid(bot) and bot.alive:
			center += bot.global_position
			count += 1
	if count > 0:
		center /= float(count)
		focus = focus.lerp(center, 1.0 - exp(-0.8 * delta))
	angle += delta * 0.04
	world.god.yaw = angle
	world.god.snap(focus)
	world.god.set_distance(72.0)
	world.god.update(delta)
	if elapsed >= 1.0:
		elapsed = 0.0
		if world.hud.stats_label != null:
			world.hud.stats_label.text = "SPECTATEUR | Équipes %d • Bots actifs %d" % [GameState.bot_team_count, count]
