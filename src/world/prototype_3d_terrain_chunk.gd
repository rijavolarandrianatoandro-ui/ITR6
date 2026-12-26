class_name Prototype3DTerrainChunk
extends Node3D

## Chunk de relief : LOD visuel calculé depuis le même HeightMap que la collision.
const SIZE: float = 128.0
const LOD_STEPS: Array[float] = [8.0, 16.0, 32.0]
const LOD_DISTANCE: Array[float] = [320.0, 820.0]
const COLLISION_RADIUS: float = 300.0
const SKIRT_DEPTH: float = 5.0
const TERRAIN_SHADER: Shader = preload("res://src/world/wilderness_terrain.gdshader")

var cell: Vector2i = Vector2i.ZERO
var _map: RTSMapGenerator = null
var _terrain_data: GlbTerrainData = null
var _camera: Camera3D = null
var _focus: Node3D = null
var _lod_nodes: Array[MeshInstance3D] = []
var _collision: CollisionShape3D = null
var _last_lod: int = -1
var _last_collision_state: bool = false
var _material: ShaderMaterial = null


func setup(chunk_cell: Vector2i, map_data: RTSMapGenerator, terrain_data: GlbTerrainData, camera: Camera3D,
		focus: Node3D) -> void:
	cell = chunk_cell
	_map = map_data
	_terrain_data = terrain_data
	_camera = camera
	_focus = focus
	_material = ShaderMaterial.new()
	_material.shader = TERRAIN_SHADER
	for lod_index: int in LOD_STEPS.size():
		var terrain_mesh: MeshInstance3D = MeshInstance3D.new()
		terrain_mesh.name = "TerrainLOD%d" % lod_index
		terrain_mesh.material_override = _terrain_data.terrain_material if _terrain_data != null and _terrain_data.terrain_material != null else _material
		terrain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terrain_mesh.visible = false
		add_child(terrain_mesh)
		_lod_nodes.append(terrain_mesh)
	_build_collision()


func set_camera(active_camera: Camera3D) -> void:
	_camera = active_camera


func _process(_delta: float) -> void:
	_update_lod()


func _world_origin() -> Vector2:
	return Vector2(float(cell.x) * SIZE - SIZE * 0.5,
		float(cell.y) * SIZE - SIZE * 0.5)


func _height(local_x: float, local_z: float) -> float:
	var origin: Vector2 = _world_origin()
	if _terrain_data != null and _terrain_data.valid:
		var world_x: float = origin.x + local_x
		var world_z: float = origin.y + local_z
		if _terrain_data.contains_world_point(world_x, world_z):
			return _terrain_data.sample_height(world_x, world_z)
	if _map == null:
		return 0.0
	return _map.sample_world_height(origin.x + local_x, origin.y + local_z)


func _build_mesh(step: float, with_skirts: bool = true) -> ArrayMesh:
	if _terrain_data != null and _terrain_data.valid:
		return _terrain_data.build_chunk(cell, SIZE, step)
	var segments: int = int(round(SIZE / step))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in segments:
		for x: int in segments:
			var x0: float = float(x) * step
			var x1: float = float(x + 1) * step
			var z0: float = float(z) * step
			var z1: float = float(z + 1) * step
			var p00: Vector3 = Vector3(x0, _height(x0, z0), z0)
			var p10: Vector3 = Vector3(x1, _height(x1, z0), z0)
			var p01: Vector3 = Vector3(x0, _height(x0, z1), z1)
			var p11: Vector3 = Vector3(x1, _height(x1, z1), z1)
			tool.add_vertex(p00)
			tool.add_vertex(p01)
			tool.add_vertex(p10)
			tool.add_vertex(p10)
			tool.add_vertex(p01)
			tool.add_vertex(p11)
	if with_skirts:
		_add_skirts(tool, segments, step)
	tool.index()
	tool.generate_normals()
	return tool.commit()


func _add_skirts(tool: SurfaceTool, segments: int, step: float) -> void:
	for edge: int in 4:
		for index: int in segments:
			var a: Vector3 = _edge_point(edge, float(index) * step)
			var b: Vector3 = _edge_point(edge, float(index + 1) * step)
			var a_low: Vector3 = a - Vector3.UP * SKIRT_DEPTH
			var b_low: Vector3 = b - Vector3.UP * SKIRT_DEPTH
			tool.add_vertex(a)
			tool.add_vertex(b)
			tool.add_vertex(a_low)
			tool.add_vertex(b)
			tool.add_vertex(b_low)
			tool.add_vertex(a_low)


func _edge_point(edge: int, along: float) -> Vector3:
	var across: float = SIZE
	var x: float = 0.0
	var z: float = 0.0
	match edge:
		0:
			x = along
			z = 0.0
		1:
			x = across
			z = along
		2:
			x = across - along
			z = across
		_:
			x = 0.0
			z = across - along
	return Vector3(x, _height(x, z), z)


func _build_collision() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "TerrainBody"
	body.collision_layer = 4
	body.collision_mask = 7
	_collision = CollisionShape3D.new()
	_collision.name = "TerrainCollision"
	_collision.disabled = true
	body.add_child(_collision)
	add_child(body)
	if _focus != null and is_instance_valid(_focus) \
		and _distance_to_cell(_focus.global_position) <= COLLISION_RADIUS:
		_collision.shape = _create_collision_shape()
	_build_sea()


func _create_collision_shape() -> ConcavePolygonShape3D:
	if _terrain_data != null and _terrain_data.valid:
		var exact_shape: ConcavePolygonShape3D = _terrain_data.build_land_collision_shape(cell, SIZE)
		if exact_shape != null:
			return exact_shape
		_ensure_lod_mesh(0)
		var no_collision: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		no_collision.backface_collision = true
		return no_collision
	_ensure_lod_mesh(0)
	var near_mesh: ArrayMesh = _lod_nodes[0].mesh as ArrayMesh
	var shape: ConcavePolygonShape3D = near_mesh.create_trimesh_shape()
	shape.backface_collision = true
	return shape

func _build_sea() -> void:
	if _terrain_data == null or not _terrain_data.valid:
		return
	if not _terrain_data.has_flat_area(cell, SIZE):
		return
	var sea: MeshInstance3D = MeshInstance3D.new()
	sea.name = "SeaPlane"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(SIZE, SIZE)
	sea.mesh = plane
	sea.position = Vector3(SIZE * 0.5, 5.02, SIZE * 0.5)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.42, 0.78, 0.88)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea.material_override = material
	add_child(sea)


func _distance_to_cell(point: Vector3) -> float:
	var origin: Vector2 = _world_origin()
	var nearest_x: float = clampf(point.x, origin.x, origin.x + SIZE)
	var nearest_z: float = clampf(point.z, origin.y, origin.y + SIZE)
	return Vector2(point.x - nearest_x, point.z - nearest_z).length()


func _ensure_lod_mesh(lod_index: int) -> void:
	if lod_index < 0 or lod_index >= _lod_nodes.size():
		return
	if _lod_nodes[lod_index].mesh == null:
		_lod_nodes[lod_index].mesh = _build_mesh(LOD_STEPS[lod_index], lod_index > 0)


func _update_lod() -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	var camera_distance: float = _distance_to_chunk(_camera.global_position)
	var focus_distance: float = camera_distance
	if _focus != null and is_instance_valid(_focus):
		focus_distance = _distance_to_chunk(_focus.global_position)
	var selected_lod: int = 0
	if camera_distance > LOD_DISTANCE[1]:
		selected_lod = 2
	elif camera_distance > LOD_DISTANCE[0]:
		selected_lod = 1
	_ensure_lod_mesh(selected_lod)
	if selected_lod != _last_lod:
		for index: int in _lod_nodes.size():
			_lod_nodes[index].visible = index == selected_lod
		_last_lod = selected_lod
	var collision_enabled: bool = focus_distance <= COLLISION_RADIUS
	if _collision != null and collision_enabled and _collision.shape == null:
		_collision.set_deferred("shape", _create_collision_shape())
	if _collision != null and collision_enabled and _collision.shape != null and not _last_collision_state:
		_collision.set_deferred("disabled", false)
		_last_collision_state = true
	elif _collision != null and not collision_enabled and _last_collision_state:
		_collision.set_deferred("disabled", true)
		_last_collision_state = false


func _distance_to_chunk(point: Vector3) -> float:
	var nearest_x: float = clampf(point.x, global_position.x, global_position.x + SIZE)
	var nearest_z: float = clampf(point.z, global_position.z, global_position.z + SIZE)
	return Vector2(point.x - nearest_x, point.z - nearest_z).length()
