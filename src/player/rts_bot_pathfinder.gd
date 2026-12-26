class_name RTSBotPathfinder
extends RefCounted

## Navigation déterministe en grille A* pour le déplacement tactique des bots.

const GRID_SIZE: int = 72
const CELL_SIZE: float = 2.0
const REPATH_INTERVAL: float = 1.4

var grid: AStarGrid2D = AStarGrid2D.new()
var world: Prototype3D = null
var elapsed: float = 0.0
var ready: bool = false
var generation: int = 0
var walkability: PackedByteArray = PackedByteArray()


func setup(owner_world: Prototype3D, map_data: RTSMapGenerator) -> void:
	world = owner_world
	grid.region = Rect2i(0, 0, GRID_SIZE, GRID_SIZE)
	grid.cell_size = Vector2(CELL_SIZE, CELL_SIZE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	walkability.resize(GRID_SIZE * GRID_SIZE)
	walkability.fill(1)
	if map_data != null:
		for z: int in GRID_SIZE:
			for x: int in GRID_SIZE:
				var point: Vector3 = cell_to_world(Vector2i(x, z))
				if _is_water(point, map_data):
					set_walkable(Vector2i(x, z), false)
	ready = true
	generation += 1


func set_walkable(cell: Vector2i, can_walk: bool) -> void:
	if not grid.is_in_boundsv(cell):
		return
	grid.set_point_solid(cell, not can_walk)
	walkability[cell.y * GRID_SIZE + cell.x] = 1 if can_walk else 0


func find_path(from_world: Vector3, to_world: Vector3, max_distance: float = 50.0) -> PackedVector3Array:
	var empty: PackedVector3Array = PackedVector3Array()
	if not ready:
		return empty
	if from_world.distance_to(to_world) > max_distance:
		return empty
	var start: Vector2i = world_to_cell(from_world)
	var goal: Vector2i = world_to_cell(to_world)
	start = _nearest_walkable(start, 5)
	goal = _nearest_walkable(goal, 5)
	if start == Vector2i(-1, -1) or goal == Vector2i(-1, -1):
		return empty
	var ids: Array[Vector2i] = grid.get_id_path(start, goal)
	var path: PackedVector3Array = PackedVector3Array()
	for cell: Vector2i in ids:
		path.append(cell_to_world(cell))
	return path


func world_to_cell(position: Vector3) -> Vector2i:
	return Vector2i(clampi(floori(position.x / CELL_SIZE + GRID_SIZE * 0.5), 0, GRID_SIZE - 1),
		clampi(floori(position.z / CELL_SIZE + GRID_SIZE * 0.5), 0, GRID_SIZE - 1))


func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3((float(cell.x) + 0.5 - GRID_SIZE * 0.5) * CELL_SIZE, 0.0,
		(float(cell.y) + 0.5 - GRID_SIZE * 0.5) * CELL_SIZE)


func _nearest_walkable(origin: Vector2i, radius: int) -> Vector2i:
	var start: Vector2i = _clamp_cell(origin)
	if not grid.is_point_solid(start):
		return start
	for ring: int in radius + 1:
		for dx: int in range(-ring, ring + 1):
			for dz: int in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var candidate: Vector2i = _clamp_cell(start + Vector2i(dx, dz))
				if not grid.is_point_solid(candidate):
					return candidate
	return Vector2i(-1, -1)


func _clamp_cell(cell: Vector2i) -> Vector2i:
	return Vector2i(clampi(cell.x, 0, GRID_SIZE - 1), clampi(cell.y, 0, GRID_SIZE - 1))


func _is_water(point: Vector3, map_data: RTSMapGenerator) -> bool:
	var radial: float = Vector2(point.x, point.z).length()
	var config: Dictionary = map_data.config
	var water: float = float(config["water"])
	if water < 0.3:
		return false
	if map_data.map_id == 2:
		return absf(point.x) < 11.0 or radial > 34.0
	if map_data.map_id == 4:
		return sin(point.x * 0.12) * cos(point.z * 0.16) > 0.82
	if map_data.map_id in [0, 7, 8] and water > 0.35:
		return Vector2(point.x - 19.0, point.z + 16.0).length() < 8.0
	return false
