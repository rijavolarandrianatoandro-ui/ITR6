class_name RTSWorldChunk
extends Node3D

## Conteneur streamé par cellule : un chunk de terrain et ses MultiMesh de décor.
var chunk_cell: Vector2i = Vector2i.ZERO
var _camera: Camera3D = null
var _terrain: Prototype3DTerrainChunk = null


func setup(cell: Vector2i, map_data: RTSMapGenerator, terrain_data: GlbTerrainData, camera: Camera3D,
		focus: Node3D) -> void:
	chunk_cell = cell
	_camera = camera
	_terrain = Prototype3DTerrainChunk.new()
	_terrain.name = "Terrain"
	add_child(_terrain)
	_terrain.setup(cell, map_data, terrain_data, camera, focus)


func set_camera(active_camera: Camera3D) -> void:
	_camera = active_camera
	if _terrain != null:
		_terrain.set_camera(active_camera)


func _process(_delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	var centre: Vector3 = global_position + Vector3(64.0, 0.0, 64.0)
	# The renderer frustum-culls each child mesh. Culling this whole chunk by a
	# handful of sample points created visible holes when a large terrain tile
	# crossed the screen while all its corners were outside the frustum.
	visible = _camera.global_position.distance_to(centre) < 2100.0
