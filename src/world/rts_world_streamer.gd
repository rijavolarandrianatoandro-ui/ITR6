class_name RTSWorldStreamer
extends Node3D

## Monde large à chunks carrés (terrain streamé). Aucun décor/modèle low-poly ajouté.

const CHUNK_SIZE: float = 128.0
const LOAD_RADIUS: int = 4
const UNLOAD_RADIUS: int = 5

var _world: Prototype3D = null
var _terrain_data: GlbTerrainData = null
var _chunks: Dictionary = {}
var _camera: Camera3D = null
var _focus_override: Vector3 = Vector3.ZERO
var _has_focus_override: bool = false
var _map_half_extent: float = 0.0
var _chunk_positions: Dictionary = {}


func setup(owner_world: Prototype3D, active_camera: Camera3D,
		_tree_density: float = 1.0, _rock_density: float = 1.0,
		_debris_density: float = 1.0) -> void:
	_world = owner_world
	_camera = active_camera
	_terrain_data = _world.builder.terrain_data
	_map_half_extent = _world.builder.world_half_extent()
	_update_chunks()


func update_camera(active_camera: Camera3D) -> void:
	_camera = active_camera
	for chunk_value: Variant in _chunks.values():
		var chunk: Node = chunk_value as Node
		if is_instance_valid(chunk) and chunk.has_method("set_camera"):
			chunk.call("set_camera", active_camera)


func update_focus(world_position: Vector3) -> void:
	var next_cell: Vector2i = _cell_of(world_position)
	var focus_cell_changed: bool = not _has_focus_override \
		or _cell_of(_focus_override) != next_cell
	_focus_override = world_position
	_has_focus_override = true
	if focus_cell_changed:
		_update_chunks()


func _process(_delta: float) -> void:
	_update_chunks()


func _update_chunks() -> void:
	if _world == null:
		return
	var centers: Array[Vector2i] = []
	# Keep the playable actors' ground loaded even while the player pans the God
	# camera elsewhere. Otherwise their chunks unload and they can fall through.
	if GameState.is_bot_vs_bot():
		for actor: Prototype3DActor in _world.population.bots:
			if is_instance_valid(actor) and actor.alive:
				centers.append(_cell_of(actor.global_position))
	else:
		centers.append(_cell_of(_world.player.global_position))
	if _has_focus_override:
		var camera_focus_cell: Vector2i = _cell_of(_focus_override)
		if not centers.has(camera_focus_cell):
			centers.append(camera_focus_cell)
	if centers.is_empty():
		centers.append(Vector2i.ZERO)
	var focus_cells: Array[Vector2i] = centers.duplicate()
	var wanted: Dictionary = {}
	for center: Vector2i in centers:
		for dz: int in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
			for dx: int in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
				var cell: Vector2i = center + Vector2i(dx, dz)
				if not _cell_intersects_map(cell):
					continue
				wanted[cell] = true
				_ensure_chunk(cell)
	_chunk_positions.clear()
	for center: Vector2i in centers:
		for key: Variant in wanted.keys():
			var cell: Vector2i = key as Vector2i
			if maxi(absi(cell.x - center.x), absi(cell.y - center.y)) <= 1:
				_chunk_positions[cell] = true
	for key: Variant in _chunks.keys():
		var cell: Vector2i = key as Vector2i
		if wanted.has(cell):
			continue
		var keep: bool = false
		for center: Vector2i in focus_cells:
			if maxi(absi(cell.x - center.x), absi(cell.y - center.y)) <= UNLOAD_RADIUS:
				keep = true
				break
		if not keep:
			var chunk: Node = _chunks[cell] as Node
			if is_instance_valid(chunk):
				chunk.queue_free()
			_chunks.erase(cell)


func _ensure_chunk(cell: Vector2i) -> void:
	if _chunks.has(cell):
		var existing: Node3D = _chunks[cell] as Node3D
		if is_instance_valid(existing):
			return
		_chunks.erase(cell)
	var chunk: Node3D = Node3D.new()
	chunk.set_script(load("res://src/world/rts_world_chunk.gd"))
	chunk.name = "Chunk_%d_%d" % [cell.x, cell.y]
	var chunk_origin: Vector3 = Vector3(float(cell.x) * CHUNK_SIZE - CHUNK_SIZE * 0.5,
		0.0, float(cell.y) * CHUNK_SIZE - CHUNK_SIZE * 0.5)
	chunk.position = chunk_origin
	if chunk.has_method("setup"):
		chunk.call("setup", cell, _world.map_generator, _terrain_data, _camera, _world.player)
	chunk.add_to_group("streamed_world_chunk")
	_world.add_child(chunk)
	_chunks[cell] = chunk


func _cell_intersects_map(cell: Vector2i) -> bool:
	var min_x: float = float(cell.x) * CHUNK_SIZE - CHUNK_SIZE * 0.5
	var min_z: float = float(cell.y) * CHUNK_SIZE - CHUNK_SIZE * 0.5
	var max_x: float = min_x + CHUNK_SIZE
	var max_z: float = min_z + CHUNK_SIZE
	return min_x < _map_half_extent and max_x > -_map_half_extent \
		and min_z < _map_half_extent and max_z > -_map_half_extent


func _cell_of(world_position: Vector3) -> Vector2i:
	var centered_x: float = (world_position.x + CHUNK_SIZE * 0.5) / CHUNK_SIZE
	var centered_z: float = (world_position.z + CHUNK_SIZE * 0.5) / CHUNK_SIZE
	return Vector2i(floori(centered_x), floori(centered_z))
