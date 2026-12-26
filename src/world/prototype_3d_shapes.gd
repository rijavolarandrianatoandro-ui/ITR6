class_name Prototype3DShapes
extends RefCounted

## Fabrique de formes 3D partagée par le décor du village et le terrain.
## Toutes les meshes du jeu viennent des primitives Godot (aucun asset externe),
## avec une couleur unie et une rugosité mate cohérente.

const ROUGHNESS: float = 0.92

## Matériaux et maillages réutilisés : les maisons, les lampes et les caisses
## partagent les mêmes, ce qui permet au rendu de regrouper les dessins.
static var _materials: Dictionary = {}
static var _boxes: Dictionary = {}


static func material(tint: Color) -> StandardMaterial3D:
	var key: String = tint.to_html()
	if not _materials.has(key):
		var surface: StandardMaterial3D = StandardMaterial3D.new()
		surface.albedo_color = tint
		surface.roughness = ROUGHNESS
		_materials[key] = surface
	return _materials[key]


## Boîte de taille (1,1,1) mise à l'échelle : un seul maillage pour tout le décor.
static func _box_mesh(tint: Color) -> BoxMesh:
	var key: String = tint.to_html()
	if not _boxes.has(key):
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = material(tint)
		_boxes[key] = mesh
	return _boxes[key]


static func box(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	item.mesh = _box_mesh(tint)
	item.scale = size
	item.position = at
	parent.add_child(item)
	return item


## Boîte inclinée : sert aux pans de toit (rotation autour de l'axe X).
static func rotated_box(parent: Node3D, at: Vector3, size: Vector3, tint: Color,
		pitch: float) -> MeshInstance3D:
	var item: MeshInstance3D = box(parent, at, size, tint)
	item.rotation.x = pitch
	return item


static func cylinder(parent: Node3D, at: Vector3, top: float, bottom: float,
		height: float, tint: Color, segments: int = 8) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.material = material(tint)
	item.mesh = mesh
	item.position = at
	parent.add_child(item)
	return item


static func sphere(parent: Node3D, at: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = material(tint)
	item.mesh = mesh
	item.position = at
	parent.add_child(item)
	return item


## Bâtiment solide : un StaticBody3D de la couche « obstacles » (4) qui bloque
## les héros et les bots, sans collision entre ressources.
static func blocker(parent: Node3D, at: Vector3, size: Vector3, height: float) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = at
	body.collision_layer = 4
	body.collision_mask = 0
	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(size.x, height, size.z)
	collider.shape = shape
	collider.position.y = height * 0.5
	body.add_child(collider)
	parent.add_child(body)
	return body
