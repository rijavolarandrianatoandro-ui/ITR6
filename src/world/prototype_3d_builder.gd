class_name Prototype3DBuilder
extends RefCounted

## Fabrique géométrique de la démo : cases, arbres, rochers, maisons et personnage.
## Toutes les formes viennent des primitives Mesh intégrées à Godot.

const GRID_SIZE: int = 24
const TILE_SIZE: float = 2.0
const PLAYER_SKIN: Color = Color(0.88, 0.94, 1.0)

var _root: Node3D = null


func build(root: Node3D, player: CharacterBody3D) -> Node3D:
	_root = root
	_build_ground()
	_build_scenery()
	return build_actor_visual(player, ClanData.Clan.WARRIOR, false)


## Construit le même modèle géométrique pour un héros ou un bot de clan.
func build_actor_visual(actor: Node3D, clan_id: int, bot: bool) -> Node3D:
	var visual: Node3D = Node3D.new()
	visual.name = "BodyVisual"
	actor.add_child(visual)
	var uniform: Color = Color(1.0, 0.72, 0.75) if bot else ClanData.body_color(clan_id)
	var accent: Color = ClanData.accent_color(clan_id)
	_add_cylinder(visual, Vector3(0.0, 0.68, 0.0), 0.42, 0.32, 1.15, uniform)
	_add_sphere(visual, Vector3(0.0, 1.48, 0.0), 0.34, Color(0.98, 0.88, 0.72))
	_add_box(visual, Vector3(0.0, 0.98, -0.38), Vector3(0.32, 0.22, 0.55), accent)
	_add_cylinder(visual, Vector3(0.0, 1.93, 0.0), 0.15, 0.42, 0.38, accent)
	return visual


## Sol physique plat sous les cases, avec une couleur de terrain par tuile.
func _build_ground() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	_root.add_child(ground)
	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(GRID_SIZE * TILE_SIZE, 0.3, GRID_SIZE * TILE_SIZE)
	collider.shape = shape
	collider.position.y = -0.2
	ground.add_child(collider)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 420
	for z: int in GRID_SIZE:
		for x: int in GRID_SIZE:
			var tile: MeshInstance3D = MeshInstance3D.new()
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(TILE_SIZE - 0.05, 0.18, TILE_SIZE - 0.05)
			box.material = _material(_tile_color(rng))
			tile.mesh = box
			tile.position = Vector3((x - GRID_SIZE / 2.0) * TILE_SIZE, -0.05,
				(z - GRID_SIZE / 2.0) * TILE_SIZE)
			_root.add_child(tile)


func _tile_color(rng: RandomNumberGenerator) -> Color:
	var shade: float = rng.randf_range(0.88, 1.08)
	return Color(0.25, 0.55, 0.31) * shade


## Bâtiments de décor (les arbres et rochers sont des ressources récoltables).
func _build_scenery() -> void:
	_add_house(Vector3(-13.0, 0.0, 13.0))
	_add_house(Vector3(13.0, 0.0, -13.0))


func _add_house(at: Vector3) -> void:
	var house: Node3D = Node3D.new()
	house.position = at
	_root.add_child(house)
	_add_box(house, Vector3(0.0, 0.65, 0.0), Vector3(2.1, 1.3, 1.8), Color(0.83, 0.69, 0.48))
	_add_box(house, Vector3(0.0, 1.55, 0.0), Vector3(2.35, 0.45, 2.05), Color(0.56, 0.25, 0.18))
	_add_box(house, Vector3(0.0, 0.32, 0.92), Vector3(0.42, 0.64, 0.08), Color(0.3, 0.19, 0.12))


func _add_sphere(parent: Node3D, at: Vector3, radius: float, tint: Color) -> void:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = _material(tint)
	item.mesh = mesh
	item.position = at
	parent.add_child(item)


func _add_box(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	mesh.material = _material(tint)
	item.mesh = mesh
	item.position = at
	parent.add_child(item)


func _add_cylinder(parent: Node3D, at: Vector3, top: float, bottom: float,
		height: float, tint: Color) -> void:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 7
	mesh.material = _material(tint)
	item.mesh = mesh
	item.position = at
	parent.add_child(item)


func _material(tint: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.92
	return material
