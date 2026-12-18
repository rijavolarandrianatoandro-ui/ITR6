class_name Prototype3DResource
extends StaticBody3D

## Arbre ou rocher récoltable de la scène 3D.
## Sa destruction remet le butin à l'attaquant et retire l'obstacle visuel.

enum Kind { TREE, ROCK }

var kind: int = Kind.TREE
var hp: float = 45.0
var max_hp: float = 45.0
var world: Prototype3D = null
var _visual: Node3D = null


func setup(owner_world: Prototype3D, type: int) -> void:
	world = owner_world
	kind = type
	max_hp = 45.0 if kind == Kind.TREE else 70.0
	hp = max_hp
	collision_layer = 4
	collision_mask = 0
	add_to_group("prototype_resource")
	_visual = Node3D.new()
	_visual.name = "ResourceVisual"
	add_child(_visual)
	if kind == Kind.TREE:
		_build_tree()
	else:
		_build_rock()
	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.65
	shape.height = 2.0
	collider.shape = shape
	collider.position.y = 1.0
	add_child(collider)


func take_damage(amount: float, from: Node = null) -> void:
	hp -= amount
	Sfx.play(Sfx.Sound.CHOP_WOOD if kind == Kind.TREE else Sfx.Sound.HIT_STONE)
	if _visual != null:
		_visual.scale = Vector3.ONE * 0.92 if fposmod(hp, 2.0) < 1.0 else Vector3.ONE
	if hp > 0.0:
		return
	world.effects.pulse(global_position, Color(0.55, 0.9, 0.4) if kind == Kind.TREE \
		else Color(0.75, 0.8, 0.9), 1.8)
	world.effects.popup(global_position, "+6 B" if kind == Kind.TREE else "+5 P",
		Color(0.8, 1.0, 0.65))
	if from is Prototype3DActor:
		var actor: Prototype3DActor = from as Prototype3DActor
		actor.add_loot(6 if kind == Kind.TREE else 0, 5 if kind == Kind.ROCK else 0)
	world.remove_resource(self)
	queue_free()


func _build_tree() -> void:
	_add_cylinder(Vector3(0.0, 0.6, 0.0), 0.18, 0.16, 1.2, Color(0.38, 0.22, 0.12))
	_add_cylinder(Vector3(0.0, 1.65, 0.0), 0.0, 0.78, 1.65, Color(0.12, 0.42, 0.19))
	_add_cylinder(Vector3(0.0, 2.25, 0.0), 0.0, 0.5, 1.0, Color(0.2, 0.52, 0.24))


func _build_rock() -> void:
	var mesh_node: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.72
	mesh.height = 1.1
	mesh_node.mesh = mesh
	mesh_node.position.y = 0.55
	mesh_node.scale = Vector3(1.25, 0.8, 1.0)
	mesh_node.material_override = _material(Color(0.46, 0.48, 0.52))
	_visual.add_child(mesh_node)


func _add_cylinder(at: Vector3, top: float, bottom: float, tall: float, tint: Color) -> void:
	var mesh_node: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = tall
	mesh.radial_segments = 7
	mesh_node.mesh = mesh
	mesh_node.position = at
	mesh_node.material_override = _material(tint)
	_visual.add_child(mesh_node)


func _material(tint: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.92
	return material
