class_name Prototype3D
extends Node3D

## Scène 3D de survie : monde, personnage, bots, projectiles et HUD.
## Les règles de match sont portées depuis la version 2D dans cette scène parallèle.

const CAMERA_OFFSET: Vector3 = Vector3(15.0, 18.0, 15.0)

@onready var player: Prototype3DActor = $Player
@onready var camera: Camera3D = $Camera3D

var builder: Prototype3DBuilder = Prototype3DBuilder.new()
var population: Prototype3DPopulation = Prototype3DPopulation.new()
var effects: Prototype3DEffects = Prototype3DEffects.new()
var hud: Prototype3DHud = null
var _ended: bool = false
var _shake_time: float = 0.0
var _shake_strength: float = 0.0


func _ready() -> void:
	builder.build(self, player)
	player.configure(self, GameState.clan)
	player.eliminated.connect(_on_actor_eliminated)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19.0
	camera.current = true
	camera.global_position = player.global_position + CAMERA_OFFSET
	camera.look_at(player.global_position, Vector3.UP)
	effects.setup(self)
	population.setup(self, builder)
	population.spawn_resources()
	population.spawn_bots()
	hud = Prototype3DHud.new()
	add_child(hud)
	hud.setup(self, player)


func _physics_process(delta: float) -> void:
	_follow_player(delta)
	_shake_time = maxf(_shake_time - delta, 0.0)
	if Input.is_action_just_pressed("restart_match"): 
		get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		camera.size = maxf(5.0, camera.size * 0.9)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		camera.size = minf(40.0, camera.size * 1.1)


func _follow_player(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var target: Vector3 = player.global_position + CAMERA_OFFSET
	if _shake_time > 0.0:
		target += Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5),
			randf_range(-1.0, 1.0)) * _shake_strength
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-5.0 * delta))
	camera.look_at(player.global_position, Vector3.UP)


func add_camera_shake(strength: float) -> void:
	_shake_time = 0.16
	_shake_strength = maxf(_shake_strength, strength)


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


func actor_eliminated(actor: Prototype3DActor, _killer: Node) -> void:
	if actor == player:
		_ended = true
	elif bots_alive() <= 0 and not _ended:
		_ended = true


func _on_actor_eliminated(actor: Prototype3DActor) -> void:
	if actor.is_bot:
		get_tree().create_timer(0.7).timeout.connect(actor.queue_free)
