class_name Prototype3DDeployable
extends Node3D

## Tourelle offensive ou mur de l'ingénieur, avec collision et durée limitée.

enum Kind { TURRET, WALL }

const TURRET_LIFE: float = 22.0
const WALL_LIFE: float = 8.0

var world: Prototype3D = null
var owner_actor: Prototype3DActor = null
var kind: int = Kind.TURRET
var _life: float = 0.0
var _fire_timer: float = 0.0
var _head: Node3D = null


func setup(owner_world: Prototype3D, source: Prototype3DActor, type: int) -> void:
	world = owner_world
	owner_actor = source
	kind = type
	_life = TURRET_LIFE if kind == Kind.TURRET else WALL_LIFE
	position = source.global_position + source.aim * 1.65
	if kind == Kind.WALL:
		_build_wall()
	else:
		_build_turret()


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if kind == Kind.TURRET:
		_tick_turret(delta)


func _build_wall() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.5, 1.8, 0.35)
	collision.shape = shape
	collision.position.y = 0.9
	body.add_child(collision)
	add_child(body)
	var wall: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = shape.size
	mesh.material = _material(ClanData.accent_color(owner_actor.clan), 0.35)
	wall.mesh = mesh
	wall.position.y = 0.9
	add_child(wall)
	rotation.y = atan2(owner_actor.aim.x, owner_actor.aim.z)
	world.effects.pulse(global_position, ClanData.accent_color(owner_actor.clan), 2.0)


func _build_turret() -> void:
	_add_cylinder(Vector3(0.0, 0.28, 0.0), 0.48, 0.58, 0.56, Color(0.3, 0.34, 0.4))
	var head: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.55, 0.45, 0.8)
	mesh.material = _material(ClanData.accent_color(owner_actor.clan), 0.28)
	head.mesh = mesh
	head.position.y = 0.72
	add_child(head)
	_head = head


func _tick_turret(delta: float) -> void:
	_fire_timer -= delta
	var target: Prototype3DActor = _nearest_target()
	if target == null:
		return
	var aim: Vector3 = target.global_position + Vector3.UP * 0.9 - global_position - Vector3.UP * 0.7
	aim.y = 0.0
	if aim.length_squared() < 0.01:
		return
	if _head != null:
		_head.look_at(_head.global_position + aim, Vector3.UP)
	if _fire_timer <= 0.0 and owner_actor != null and is_instance_valid(owner_actor):
		_fire_timer = 0.8
		var shot: Prototype3DProjectile = Prototype3DProjectile.new()
		world.add_child(shot)
		shot.setup(owner_actor, aim.normalized(), 16.0, 15.0, 24.0)
		shot.global_position = global_position + Vector3.UP * 0.9 + aim.normalized() * 0.5
		Sfx.play(Sfx.Sound.SHOOT_ARROW, -3.0)


func _nearest_target() -> Prototype3DActor:
	if owner_actor == null or not is_instance_valid(owner_actor):
		return null
	var best: Prototype3DActor = null
	var distance: float = 13.0
	for node: Node in get_tree().get_nodes_in_group("prototype_damageable"):
		var actor: Prototype3DActor = node as Prototype3DActor
		if actor == null or not actor.alive or actor.is_bot == owner_actor.is_bot:
			continue
		var next_distance: float = global_position.distance_to(actor.global_position)
		if next_distance < distance:
			distance = next_distance
			best = actor
	return best


func _add_cylinder(at: Vector3, top: float, bottom: float, height: float, tint: Color) -> void:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.material = _material(tint, 0.0)
	item.mesh = mesh
	item.position = at
	add_child(item)


func _material(tint: Color, alpha: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(tint.r, tint.g, tint.b, 1.0 - alpha)
	material.roughness = 0.56
	if alpha > 0.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.emission_enabled = true
		material.emission = tint * 0.22
	return material
