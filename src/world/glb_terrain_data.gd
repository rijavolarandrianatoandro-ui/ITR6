class_name GlbTerrainData
extends RefCounted

const MAP_PATH: String = "res://map.glb"
const BIN_SIZE: float = 8.0
const FLAT_Y: float = 5.05
const HEIGHT_CELL: float = 4.0

var _vertices: PackedVector3Array = PackedVector3Array()
var _transform: Transform3D = Transform3D.IDENTITY
var _inverse_transform: Transform3D = Transform3D.IDENTITY
var bounds: AABB = AABB()
var terrain_material: Material = null
var _triangle_bins: Dictionary = {}
var valid: bool = false

var _world_min_x: float = 0.0
var _world_min_z: float = 0.0
var _world_max_x: float = 0.0
var _world_max_z: float = 0.0
var _height_cols: int = 0
var _height_rows: int = 0
var _height_grid: PackedFloat32Array = PackedFloat32Array()

func load_map() -> bool:
	if valid:
		return true
	var packed: PackedScene = load(MAP_PATH) as PackedScene
	if packed == null:
		return false
	var root: Node3D = packed.instantiate() as Node3D
	if root == null:
		return false
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		root.free()
		return false
	var mesh_node: MeshInstance3D = meshes[0] as MeshInstance3D
	if mesh_node.mesh == null:
		root.free()
		return false
	_transform = mesh_node.transform
	_inverse_transform = _transform.affine_inverse()
	if mesh_node.mesh.get_surface_count() > 0:
		terrain_material = mesh_node.mesh.surface_get_material(0)
	_vertices = mesh_node.mesh.get_faces()
	root.free()
	if _vertices.size() < 3:
		return false
	bounds = AABB(_vertices[0], Vector3.ZERO)
	for vertex: Vector3 in _vertices:
		bounds = bounds.expand(vertex)
	valid = bounds.size.x > 0.0 and bounds.size.z > 0.0
	_triangle_bins.clear()
	if valid:
		var local_corner_a: Vector3 = _transform * Vector3(bounds.position.x, 0.0, bounds.position.z)
		var local_corner_b: Vector3 = _transform * Vector3(bounds.end.x, 0.0, bounds.end.z)
		_world_min_x = minf(local_corner_a.x, local_corner_b.x)
		_world_max_x = maxf(local_corner_a.x, local_corner_b.x)
		_world_min_z = minf(local_corner_a.z, local_corner_b.z)
		_world_max_z = maxf(local_corner_a.z, local_corner_b.z)
		for index: int in range(0, _vertices.size(), 3):
			var a: Vector3 = _vertices[index]
			var b: Vector3 = _vertices[index + 1]
			var c: Vector3 = _vertices[index + 2]
			var min_x: int = floori(minf(a.x, minf(b.x, c.x)) / BIN_SIZE)
			var max_x: int = floori(maxf(a.x, maxf(b.x, c.x)) / BIN_SIZE)
			var min_z: int = floori(minf(a.z, minf(b.z, c.z)) / BIN_SIZE)
			var max_z: int = floori(maxf(a.z, maxf(b.z, c.z)) / BIN_SIZE)
			for bin_z: int in range(min_z, max_z + 1):
				for bin_x: int in range(min_x, max_x + 1):
					var key: Vector2i = Vector2i(bin_x, bin_z)
					var triangles: PackedInt32Array = _triangle_bins.get(key, PackedInt32Array())
					triangles.append(index)
					_triangle_bins[key] = triangles
		# Height grid is built lazily only when needed; current source map is small and mostly flat.
	return valid

func _build_height_grid() -> void:
	if not _height_grid.is_empty():
		return
	_height_cols = int(ceil((_world_max_x - _world_min_x) / HEIGHT_CELL)) + 1
	_height_rows = int(ceil((_world_max_z - _world_min_z) / HEIGHT_CELL)) + 1
	_height_grid = PackedFloat32Array()
	_height_grid.resize(_height_cols * _height_rows)
	var base_y: float = _transform.origin.y + 5.0
	for i: int in _height_grid.size():
		_height_grid[i] = -INF
	for index: int in range(0, _vertices.size(), 3):
		var wa: Vector3 = _transform * _vertices[index]
		var wb: Vector3 = _transform * _vertices[index + 1]
		var wc: Vector3 = _transform * _vertices[index + 2]
		var min_x: float = minf(wa.x, minf(wb.x, wc.x))
		var max_x: float = maxf(wa.x, maxf(wb.x, wc.x))
		var min_z: float = minf(wa.z, minf(wb.z, wc.z))
		var max_z: float = maxf(wa.z, maxf(wb.z, wc.z))
		var col0: int = clampi(int(floor((min_x - _world_min_x) / HEIGHT_CELL)), 0, _height_cols - 1)
		var col1: int = clampi(int(ceil((max_x - _world_min_x) / HEIGHT_CELL)), 0, _height_cols - 1)
		var row0: int = clampi(int(floor((min_z - _world_min_z) / HEIGHT_CELL)), 0, _height_rows - 1)
		var row1: int = clampi(int(ceil((max_z - _world_min_z) / HEIGHT_CELL)), 0, _height_rows - 1)
		for row: int in range(row0, row1 + 1):
			var world_z: float = _world_min_z + float(row) * HEIGHT_CELL
			for col: int in range(col0, col1 + 1):
				var world_x: float = _world_min_x + float(col) * HEIGHT_CELL
				var weights: Vector3 = _barycentric_world(world_x, world_z, wa, wb, wc)
				if weights.x >= -0.01 and weights.y >= -0.01 and weights.z >= -0.01:
					var y: float = wa.y * weights.x + wb.y * weights.y + wc.y * weights.z
					var idx: int = row * _height_cols + col
					if y > _height_grid[idx]:
						_height_grid[idx] = y
	for i: int in _height_grid.size():
		if not is_finite(_height_grid[i]):
			_height_grid[i] = base_y

func _barycentric_world(px: float, pz: float, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var denominator: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(denominator) < 0.000001:
		return Vector3(-1.0, -1.0, -1.0)
	var wa: float = ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / denominator
	var wb: float = ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / denominator
	return Vector3(wa, wb, 1.0 - wa - wb)

func _grid_height(world_x: float, world_z: float) -> float:
	if _height_grid.is_empty():
		_build_height_grid()
	var fx: float = clampf((world_x - _world_min_x) / HEIGHT_CELL, 0.0, float(_height_cols - 1))
	var fz: float = clampf((world_z - _world_min_z) / HEIGHT_CELL, 0.0, float(_height_rows - 1))
	var x0: int = int(floor(fx))
	var z0: int = int(floor(fz))
	var x1: int = mini(x0 + 1, _height_cols - 1)
	var z1: int = mini(z0 + 1, _height_rows - 1)
	var tx: float = fx - float(x0)
	var tz: float = fz - float(z0)
	var h00: float = _height_grid[z0 * _height_cols + x0]
	var h10: float = _height_grid[z0 * _height_cols + x1]
	var h01: float = _height_grid[z1 * _height_cols + x0]
	var h11: float = _height_grid[z1 * _height_cols + x1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)

func has_flat_area(cell: Vector2i, chunk_size: float) -> bool:
	if not valid:
		return false
	var origin_x: float = float(cell.x) * chunk_size - chunk_size * 0.5
	var origin_z: float = float(cell.y) * chunk_size - chunk_size * 0.5
	var min_x: float = origin_x
	var max_x: float = origin_x + chunk_size
	var min_z: float = origin_z
	var max_z: float = origin_z + chunk_size
	for index: int in range(0, _vertices.size(), 3):
		var wa: Vector3 = _transform * _vertices[index]
		var wb: Vector3 = _transform * _vertices[index + 1]
		var wc: Vector3 = _transform * _vertices[index + 2]
		if maxf(wa.y, maxf(wb.y, wc.y)) > 5.05:
			continue
		if maxf(wa.x, maxf(wb.x, wc.x)) < min_x or minf(wa.x, minf(wb.x, wc.x)) > max_x:
			continue
		if maxf(wa.z, maxf(wb.z, wc.z)) < min_z or minf(wa.z, minf(wb.z, wc.z)) > max_z:
			continue
		return true
	return false

func contains_world_point(world_x: float, world_z: float) -> bool:
	if not valid:
		return false
	var local: Vector3 = _inverse_transform * Vector3(world_x, 0.0, world_z)
	return local.x >= bounds.position.x and local.x <= bounds.end.x and local.z >= bounds.position.z and local.z <= bounds.end.z

func sample_height(world_x: float, world_z: float) -> float:
	if not contains_world_point(world_x, world_z):
		return 0.0
	return _grid_height(world_x, world_z)

func build_land_collision_shape(cell: Vector2i, chunk_size: float) -> ConcavePolygonShape3D:
	var origin_x: float = float(cell.x) * chunk_size - chunk_size * 0.5
	var origin_z: float = float(cell.y) * chunk_size - chunk_size * 0.5
	var faces: PackedVector3Array = PackedVector3Array()
	var min_x: float = origin_x
	var max_x: float = origin_x + chunk_size
	var min_z: float = origin_z
	var max_z: float = origin_z + chunk_size
	for index: int in range(0, _vertices.size(), 3):
		var wa: Vector3 = _transform * _vertices[index]
		var wb: Vector3 = _transform * _vertices[index + 1]
		var wc: Vector3 = _transform * _vertices[index + 2]
		if maxf(wa.y, maxf(wb.y, wc.y)) <= 5.05:
			continue
		if maxf(wa.x, maxf(wb.x, wc.x)) < min_x or minf(wa.x, minf(wb.x, wc.x)) > max_x:
			continue
		if maxf(wa.z, maxf(wb.z, wc.z)) < min_z or minf(wa.z, minf(wb.z, wc.z)) > max_z:
			continue
		faces.append(Vector3(wa.x - origin_x, wa.y, wa.z - origin_z))
		faces.append(Vector3(wb.x - origin_x, wb.y, wb.z - origin_z))
		faces.append(Vector3(wc.x - origin_x, wc.y, wc.z - origin_z))
	if faces.is_empty():
		return null
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape

func build_chunk(cell: Vector2i, chunk_size: float, step: float) -> ArrayMesh:
	var origin_x: float = float(cell.x) * chunk_size - chunk_size * 0.5
	var origin_z: float = float(cell.y) * chunk_size - chunk_size * 0.5
	var segments: int = maxi(1, ceili(chunk_size / step))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in segments:
		for x: int in segments:
			var x0: float = float(x) * chunk_size / float(segments)
			var x1: float = float(x + 1) * chunk_size / float(segments)
			var z0: float = float(z) * chunk_size / float(segments)
			var z1: float = float(z + 1) * chunk_size / float(segments)
			var gx0: float = origin_x + x0
			var gx1: float = origin_x + x1
			var gz0: float = origin_z + z0
			var gz1: float = origin_z + z1
			tool.add_vertex(Vector3(x0, sample_height(gx0, gz0), z0))
			tool.add_vertex(Vector3(x0, sample_height(gx0, gz1), z1))
			tool.add_vertex(Vector3(x1, sample_height(gx1, gz0), z0))
			tool.add_vertex(Vector3(x1, sample_height(gx1, gz0), z0))
			tool.add_vertex(Vector3(x0, sample_height(gx0, gz1), z1))
			tool.add_vertex(Vector3(x1, sample_height(gx1, gz1), z1))
	tool.index()
	tool.generate_normals()
	return tool.commit()

func _barycentric(px: float, pz: float, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var denominator: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(denominator) < 0.000001:
		return Vector3(-1.0, -1.0, -1.0)
	var wa: float = ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / denominator
	var wb: float = ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / denominator
	return Vector3(wa, wb, 1.0 - wa - wb)
