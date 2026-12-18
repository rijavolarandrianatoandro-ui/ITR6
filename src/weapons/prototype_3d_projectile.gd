class_name Prototype3DProjectile
extends Area3D

## Projectile 3D rapide avec collision sphérique et petit mesh lumineux.

var direction: Vector3 = Vector3.FORWARD
var speed: float = 8.0
var damage: float = 20.0
var max_distance: float = 16.0
var travelled: float = 0.0
var shooter: Prototype3DActor = null


func setup(source: Prototype3DActor, aim: Vector3, hit_power: float,
		velocity_speed: float, reach: float) -> void:
	shooter = source
	direction = aim.normalized()
	speed = velocity_speed
	damage = hit_power
	max_distance = reach
	position = source.global_position + Vector3.UP * 1.0 + direction * 0.75
	collision_layer = 8
	collision_mask = 1 if source.is_bot else 6
	body_entered.connect(_on_body_entered)
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	var sphere_shape: SphereShape3D = SphereShape3D.new()
	sphere_shape.radius = 0.18
	shape_node.shape = sphere_shape
	add_child(shape_node)
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.82, 0.4)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.62, 0.18)
	mesh.material = material
	visual.mesh = mesh
	add_child(visual)


func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	global_position += direction * step
	travelled += step
	if travelled >= max_distance:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body == shooter:
		return
	if body is Prototype3DActor:
		var target: Prototype3DActor = body as Prototype3DActor
		if target.is_bot == shooter.is_bot:
			return
		target.take_damage(damage, shooter)
		_spawn_hit(Color(1.0, 0.55, 0.35))
		queue_free()
	elif body is Prototype3DResource and not shooter.is_bot:
		(body as Prototype3DResource).take_damage(damage, shooter)
		_spawn_hit(Color(0.85, 0.9, 0.75))
		queue_free()


func _spawn_hit(tint: Color) -> void:
	var world_node: Prototype3D = get_tree().current_scene as Prototype3D
	if world_node != null:
		world_node.effects.pulse(global_position, tint, 0.9)
