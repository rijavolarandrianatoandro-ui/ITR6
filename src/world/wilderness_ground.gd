class_name WildernessGround
extends MeshInstance3D

## Surface d'herbe continue, sans tuiles ni jointures visibles.

const GRID_SIZE: int = 128
const EXTENT: float = 160.0
const TERRAIN_SHADER: Shader = preload("res://src/world/wilderness_terrain.gdshader")
var map_data: RTSMapGenerator = null


func build() -> void:
	if map_data == null:
		map_data = RTSMapGenerator.new()
		map_data.generate(GameState.active_map, GameState.match_seed)
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	var step: float = EXTENT * 2.0 / float(GRID_SIZE)
	for z: int in GRID_SIZE + 1:
		for x: int in GRID_SIZE + 1:
			var world_x: float = -EXTENT + float(x) * step
			var world_z: float = -EXTENT + float(z) * step
			var height: float = _sample_height(Vector2(world_x, world_z))
			if absf(world_x) > 40.0 or absf(world_z) > 40.0:
				height -= minf(12.0, maxf(absf(world_x), absf(world_z)) - 40.0) * 0.65
			vertices.append(Vector3(world_x, height, world_z))
			normals.append(Vector3.UP)
	for z: int in GRID_SIZE:
		for x: int in GRID_SIZE:
			var north_west: int = z * (GRID_SIZE + 1) + x
			var north_east: int = north_west + 1
			var south_west: int = north_west + GRID_SIZE + 1
			var south_east: int = south_west + 1
			indices.append_array(PackedInt32Array([north_west, south_west, north_east,
				north_east, south_west, south_east]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh: ArrayMesh = ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = terrain_mesh
	var terrain_material: ShaderMaterial = ShaderMaterial.new()
	terrain_material.shader = TERRAIN_SHADER
	material_override = terrain_material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _sample_height(world_point: Vector2) -> float:
	if map_data == null:
		return 0.0
	var x: int = clampi(roundi((world_point.x + EXTENT) / (EXTENT * 2.0) * (map_data.MAP_SIZE - 1)), 0, map_data.MAP_SIZE - 1)
	var z: int = clampi(roundi((world_point.y + EXTENT) / (EXTENT * 2.0) * (map_data.MAP_SIZE - 1)), 0, map_data.MAP_SIZE - 1)
	var height: float = map_data.height_grid[z * map_data.MAP_SIZE + x]
	return height * 1.8
