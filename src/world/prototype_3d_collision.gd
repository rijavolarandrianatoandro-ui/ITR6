class_name Prototype3DCollision
extends RefCounted

## Fabrique des collisions simples et solides pour les décors statiques.


static func add_primitive_collision(root: Node3D, mesh_node: MeshInstance3D,
		layer: int = 4) -> StaticBody3D:
	if mesh_node.mesh == null:
		return null
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "%sCollision" % mesh_node.name
	body.collision_layer = layer
	body.collision_mask = 0
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: Shape3D = mesh_node.mesh.create_trimesh_shape()
	if shape == null:
		return null
	collision.shape = shape
	body.add_child(collision)
	body.transform = mesh_node.transform
	var mesh_parent: Node3D = mesh_node.get_parent() as Node3D
	if mesh_parent != null:
		mesh_parent.add_child(body)
	else:
		root.add_child(body)
	return body
