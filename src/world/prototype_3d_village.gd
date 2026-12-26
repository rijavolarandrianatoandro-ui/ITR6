class_name Prototype3DVillage
extends RefCounted

## Environnement naturel minimal : terrain streamé + eau. Aucun décor/modèle low-poly.

const LAKE_MATERIAL: Shader = preload("res://src/world/wilderness_water.gdshader")
const OCEAN_MATERIAL: Shader = preload("res://src/world/wilderness_water.gdshader")

var _root: Node3D = null
var _builder: Prototype3DBuilder = null
var map_id: int = 0
var map_config: Dictionary = {}


func build(root: Node3D, builder: Prototype3DBuilder) -> void:
	_root = root
	_builder = builder
	if _builder.map_data != null:
		map_id = _builder.map_data.map_id
	map_id = GameState.active_map
	map_config = RTSMapCatalog.definition(map_id)
	_add_ocean()
	_add_map_water()
	var streamer: RTSWorldStreamer = RTSWorldStreamer.new()
	streamer.name = "WorldStreamer"
	_root.add_child(streamer)
	streamer.setup(_root as Prototype3D, _root.get_node("Camera3D") as Camera3D)


func _add_ocean() -> void:
	var ocean_extent: float = _builder.world_half_extent() * 2.2
	var sea_y: float = _builder.map_data.SEA_LEVEL if _builder.map_data != null else -0.8
	var ocean_body: Area3D = Area3D.new()
	ocean_body.name = "MapOcean"
	ocean_body.collision_layer = 8
	ocean_body.collision_mask = 0
	ocean_body.add_to_group("water")
	var ocean_collision: CollisionShape3D = CollisionShape3D.new()
	var ocean_shape: BoxShape3D = BoxShape3D.new()
	ocean_shape.size = Vector3(ocean_extent, 0.2, ocean_extent)
	ocean_body.position.y = sea_y
	ocean_collision.shape = ocean_shape
	ocean_collision.position.y = 0.0
	ocean_body.add_child(ocean_collision)
	_root.add_child(ocean_body)
	var ocean: MeshInstance3D = MeshInstance3D.new()
	ocean.name = "OceanVisual"
	var ocean_mesh: PlaneMesh = PlaneMesh.new()
	ocean_mesh.size = Vector2(ocean_extent, ocean_extent)
	ocean_mesh.subdivide_width = 0
	ocean_mesh.subdivide_depth = 0
	ocean.mesh = ocean_mesh
	ocean.position.y = sea_y
	var ocean_material: ShaderMaterial = ShaderMaterial.new()
	ocean_material.shader = OCEAN_MATERIAL
	ocean_material.set_shader_parameter("water_color", Color(0.16, 0.40, 0.52, 1.0))
	ocean_material.set_shader_parameter("wave_scale", 0.04)
	ocean_material.set_shader_parameter("wave_strength", 0.0)
	ocean_material.set_shader_parameter("map_type", map_id)
	ocean.material_override = ocean_material
	ocean_material.resource_local_to_scene = true
	ocean_material.render_priority = 1
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(ocean)


func _add_map_water() -> void:
	if GameState.is_bot_vs_bot():
		return
	if _builder.map_data != null and _builder.map_data.is_madagascar():
		# Madagascar: water is handled by the island mask / sea level (surface only).
		return
	var water: float = float(map_config["water"])
	if water <= 0.12:
		return
	var centers: Array[Vector2] = []
	if map_id == 2:
		centers = [Vector2(-23.0, 0.0), Vector2(23.0, 0.0)]
	elif map_id == 4:
		centers = [Vector2(-15.0, -11.0), Vector2(14.0, 12.0)]
	elif map_id in [7, 8]:
		centers = [Vector2(18.0, -18.0)]
	elif map_id in [1, 3, 6]:
		centers = [Vector2(24.0, 10.0)]
	else:
		centers = [Vector2(-18.0, -19.0)]
	for index: int in centers.size():
		var center: Vector2 = centers[index]
		var lake_body: StaticBody3D = StaticBody3D.new()
		lake_body.name = "MapWater_%02d" % index
		lake_body.collision_layer = 8
		lake_body.collision_mask = 0
		lake_body.add_to_group("water")
		var lake_collision: CollisionShape3D = CollisionShape3D.new()
		var lake_shape: CylinderShape3D = CylinderShape3D.new()
		lake_shape.radius = clampf(4.0 + water * 7.0, 3.0, 10.0)
		lake_shape.height = 0.08
		lake_collision.shape = lake_shape
		lake_body.add_child(lake_collision)
		var lake: MeshInstance3D = MeshInstance3D.new()
		lake.name = "MapWaterVisual_%02d" % index
		var lake_mesh: CylinderMesh = CylinderMesh.new()
		lake_mesh.top_radius = 1.0
		lake_mesh.bottom_radius = 1.0
		lake_mesh.height = 0.08
		lake_mesh.radial_segments = 10
		lake.mesh = lake_mesh
		var radius: float = clampf(4.0 + water * 7.0, 3.0, 10.0)
		if map_id in [1, 3, 6] and index == 0:
			radius *= 0.55
		lake.position = Vector3(center.x, _builder.sample_height(Vector3(center.x, 0.0, center.y)) + 0.05, center.y)
		lake.scale = Vector3(radius, 1.0, radius * 0.72)
		lake_body.position = lake.position
		lake_shape.radius = radius * 0.72
		_root.add_child(lake_body)
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = LAKE_MATERIAL
		if map_id == 1:
			material.set_shader_parameter("water_color", Color(0.72, 0.46, 0.18, 0.95))
		elif map_id == 7:
			material.set_shader_parameter("water_color", Color(0.45, 0.76, 0.88, 0.95))
		elif map_id == 6:
			material.set_shader_parameter("water_color", Color(0.35, 0.18, 0.10, 0.95))
		lake.material_override = material
		lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(lake)


# (ancien décor / formes procédurales supprimés : terrain + eau uniquement)


# (ancien décor de lac/montagnes GLB supprimé : le monde est généré en low-poly)


# (montagnes décoratives supprimées : relief géré par la heightmap / rendu low-poly)
