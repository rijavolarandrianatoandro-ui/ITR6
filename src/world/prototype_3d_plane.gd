class_name Prototype3DPlane
extends Node3D

## Avion de largage 3D : traverse la carte et embarque les acteurs au départ.

signal finished

@export var speed: float = 14.0

var direction: Vector3 = Vector3.FORWARD
var boarded: Array[Prototype3DActor] = []
var active: bool = true
## Distance de sortie : l'avion se libère une fois hors de ces limites.
var exit_bounds: float = 46.0


func setup(from: Vector3, dir: Vector3, bounds: float = 46.0) -> void:
	position = from
	direction = Vector3(dir.x, 0.0, dir.z).normalized()
	exit_bounds = bounds
	_build_mesh()


func board(actor: Prototype3DActor) -> void:
	if not boarded.has(actor):
		boarded.append(actor)


func unboard(actor: Prototype3DActor) -> void:
	boarded.erase(actor)


func _physics_process(delta: float) -> void:
	if not active:
		return
	global_position += direction * speed * delta
	for actor: Prototype3DActor in boarded:
		if is_instance_valid(actor):
			actor.global_position = global_position
	if absf(global_position.x) > exit_bounds or absf(global_position.z) > exit_bounds:
		active = false
		finished.emit()
		queue_free()


func _build_mesh() -> void:
	_add_box(Vector3.ZERO, Vector3(2.8, 0.35, 0.55), Color(0.92, 0.95, 1.0))
	_add_box(Vector3(-0.2, 0.0, 0.0), Vector3(0.9, 0.12, 2.8), Color(0.75, 0.82, 0.95))
	_add_box(Vector3(-1.2, 0.22, 0.0), Vector3(0.45, 0.55, 0.18), Color(0.86, 0.28, 0.24))


func _add_box(at: Vector3, size: Vector3, tint: Color) -> void:
	var mesh_node: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.6
	mesh.material = material
	mesh_node.mesh = mesh
	mesh_node.position = at
	add_child(mesh_node)
