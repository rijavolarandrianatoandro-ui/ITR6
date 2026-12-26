class_name RTSMapGenerator
extends RefCounted

## Générateur commun : les différences de carte viennent uniquement des paramètres/catalogue.

const MAP_SIZE: int = 72
const DEFAULT_SEED: int = 0
const CORE_HALF_EXTENT: float = 160.0
const WORLD_HALF_EXTENT: float = 2048.0
const MADAGASCAR_HALF_EXTENT: float = 3200.0
const MADAGASCAR_ISLAND_HALF_W: float = 900.0
const MADAGASCAR_ISLAND_HALF_H: float = 1650.0
const SEA_LEVEL: float = -0.8
const MADAGASCAR_MAP_ID: int = 10

var map_id: int = 0
var map_seed: int = 0
var config: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var height_grid: PackedFloat32Array = PackedFloat32Array()
var terrain_data: GlbTerrainData = GlbTerrainData.new()
var resource_sites: Array[Dictionary] = []
var spawn_points: Array[Vector3] = []


func generate(selected_map: int, chosen_seed: int) -> void:
	terrain_data.load_map()
	map_id = clampi(selected_map, 0, RTSMapCatalog.COUNT - 1)
	map_seed = chosen_seed if chosen_seed != DEFAULT_SEED else randi()
	rng.seed = hash("%d:%d" % [map_seed, map_id])
	config = RTSMapCatalog.definition(map_id)
	height_grid.resize(MAP_SIZE * MAP_SIZE)
	resource_sites.clear()
	spawn_points.clear()
	_generate_height_field()
	_generate_spawns()
	_generate_resources()


func is_madagascar() -> bool:
	return map_id == MADAGASCAR_MAP_ID


func world_half_extent() -> float:
	return MADAGASCAR_HALF_EXTENT if is_madagascar() else WORLD_HALF_EXTENT


func is_land_at(world_x: float, world_z: float) -> bool:
	if terrain_data != null and terrain_data.valid and terrain_data.contains_world_point(world_x, world_z):
		return terrain_data.sample_height(world_x, world_z) > SEA_LEVEL + 0.2
	if is_madagascar():
		return _madagascar_land(world_x, world_z) > 0.0
	return sample_world_height(world_x, world_z) > SEA_LEVEL + 0.2


func is_water_at(world_x: float, world_z: float) -> bool:
	if terrain_data != null and terrain_data.valid and terrain_data.contains_world_point(world_x, world_z):
		return terrain_data.sample_height(world_x, world_z) <= SEA_LEVEL + 0.15
	if is_madagascar():
		return _madagascar_land(world_x, world_z) <= 0.0
	# Carte "Îles jumelles" : canaux/mer spéciaux.
	if map_id == 2:
		return absf(world_x) > 12.0 and Vector2(world_x, world_z).length() > 15.0
	return sample_world_height(world_x, world_z) <= SEA_LEVEL + 0.15


## Échantillon de terrain continu en coordonnées monde, partagé par rendu,
## collisions et positionnement. Le noyau existant reste inchangé; les terres
## extérieures se prolongent avec un bruit déterministe raccordé en douceur.
func sample_world_height(world_x: float, world_z: float) -> float:
	if terrain_data != null and terrain_data.valid and terrain_data.contains_world_point(world_x, world_z):
		return terrain_data.sample_height(world_x, world_z)
	if is_madagascar():
		return _madagascar_height(world_x, world_z)
	var core_x: float = clampf(world_x, -CORE_HALF_EXTENT, CORE_HALF_EXTENT)
	var core_z: float = clampf(world_z, -CORE_HALF_EXTENT, CORE_HALF_EXTENT)
	var core_height: float = _sample_core_height(core_x, core_z)
	var outside_distance: float = maxf(absf(world_x), absf(world_z)) - CORE_HALF_EXTENT
	if outside_distance <= 0.0:
		return core_height
	var transition: float = clampf(outside_distance / 96.0, 0.0, 1.0)
	transition = transition * transition * (3.0 - 2.0 * transition)
	var broad: float = _smooth_noise(Vector2(world_x, world_z) / 92.0)
	var detail: float = _smooth_noise(Vector2(world_x + 713.0, world_z - 419.0) / 31.0)
	# Le noyau historique plonge sous le niveau marin sur son bord. Le monde
	# extérieur remonte ensuite progressivement vers des terres praticables,
	# plutôt que de rester entièrement noyé sous le plan d'océan.
	return core_height + transition * (28.0 + broad * 8.0 + detail * 2.0)


func _sample_core_height(world_x: float, world_z: float) -> float:
	if height_grid.size() != MAP_SIZE * MAP_SIZE:
		return 0.0
	var grid_x: float = clampf((world_x / CORE_HALF_EXTENT + 1.0) * 0.5 * float(MAP_SIZE - 1), 0.0, float(MAP_SIZE - 1))
	var grid_z: float = clampf((world_z / CORE_HALF_EXTENT + 1.0) * 0.5 * float(MAP_SIZE - 1), 0.0, float(MAP_SIZE - 1))
	var x0: int = floori(grid_x)
	var z0: int = floori(grid_z)
	var x1: int = mini(x0 + 1, MAP_SIZE - 1)
	var z1: int = mini(z0 + 1, MAP_SIZE - 1)
	var tx: float = grid_x - float(x0)
	var tz: float = grid_z - float(z0)
	var h00: float = height_grid[z0 * MAP_SIZE + x0]
	var h10: float = height_grid[z0 * MAP_SIZE + x1]
	var h01: float = height_grid[z1 * MAP_SIZE + x0]
	var h11: float = height_grid[z1 * MAP_SIZE + x1]
	var raw_height: float = lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
	var edge_drop: float = 0.0
	if absf(world_x) > 40.0 or absf(world_z) > 40.0:
		edge_drop = minf(12.0, maxf(absf(world_x), absf(world_z)) - 40.0) * 0.65
	return (raw_height - edge_drop) * 1.8


func _generate_height_field() -> void:
	var terrain: int = int(config["terrain"])
	var center: float = float(MAP_SIZE - 1) * 0.5
	for z: int in MAP_SIZE:
		for x: int in MAP_SIZE:
			var nx: float = (float(x) - center) / center
			var nz: float = (float(z) - center) / center
			var radial: float = Vector2(nx, nz).length()
			var noise: float = _smooth_noise(Vector2(x, z) * 0.065)
			var height: float = noise * 1.4
			match terrain:
				1:
					height += sin(float(x) * 0.12) * 0.12
				4:
					height -= maxf(0.0, 0.55 - absf(noise)) * 0.5
				5:
					height += 0.18 * noise
				6:
					height += maxf(0.0, 1.2 - radial * 1.4) * (0.7 + noise)
				7:
					height += noise * 0.5
				8:
					height += maxf(0.0, 0.7 - radial) * 0.45
				9:
					height += maxf(0.0, 0.85 - radial) * 0.35
			if terrain in [0, 2, 4, 8, 9] and radial > 0.55:
				height -= clampf((radial - 0.55) * 1.3, 0.0, 1.0)
			height_grid[z * MAP_SIZE + x] = height


func _generate_spawns() -> void:
	var half: float = float(MAP_SIZE) * 0.5 - 5.0
	var candidates: Array[Vector3] = [
		Vector3(-half, 0.0, -half), Vector3(half, 0.0, half),
		Vector3(-half, 0.0, half), Vector3(half, 0.0, -half),
	]
	if map_id == 0:
		candidates = [Vector3(-22.0, 0.0, -20.0), Vector3(22.0, 0.0, 20.0),
			Vector3(-22.0, 0.0, 20.0), Vector3(22.0, 0.0, -20.0)]
	elif map_id == 1:
		candidates = [Vector3(-24.0, 0.0, -8.0), Vector3(24.0, 0.0, 8.0),
			Vector3(-24.0, 0.0, 8.0), Vector3(24.0, 0.0, -8.0)]
	elif map_id == 3 or map_id == 6:
		candidates = [Vector3(-26.0, 0.0, -20.0), Vector3(26.0, 0.0, 20.0),
			Vector3(-26.0, 0.0, 20.0), Vector3(26.0, 0.0, -20.0)]
	elif map_id == 4:
		candidates = [Vector3(-24.0, 0.0, -24.0), Vector3(24.0, 0.0, 24.0),
			Vector3(-24.0, 0.0, 24.0), Vector3(24.0, 0.0, -24.0)]
	elif map_id == 5:
		candidates = [Vector3(-20.0, 0.0, -20.0), Vector3(20.0, 0.0, 20.0),
			Vector3(-20.0, 0.0, 20.0), Vector3(20.0, 0.0, -20.0)]
	elif map_id == 7:
		candidates = [Vector3(-25.0, 0.0, -10.0), Vector3(25.0, 0.0, 10.0),
			Vector3(-25.0, 0.0, 10.0), Vector3(25.0, 0.0, -10.0)]
	elif map_id == 8:
		candidates = [Vector3(-22.0, 0.0, -22.0), Vector3(22.0, 0.0, 22.0),
			Vector3(-22.0, 0.0, 22.0), Vector3(22.0, 0.0, -22.0)]
	if map_id == 2:
		candidates = [Vector3(-16.0, 0.0, 0.0), Vector3(16.0, 0.0, 0.0),
			Vector3(-16.0, 0.0, 5.0), Vector3(16.0, 0.0, -5.0)]
	elif map_id == 9:
		candidates = [Vector3(-18.0, 0.0, -18.0), Vector3(18.0, 0.0, 18.0),
			Vector3(-18.0, 0.0, 18.0), Vector3(18.0, 0.0, -18.0)]
	elif map_id == MADAGASCAR_MAP_ID:
		# Spawn on land in distinct regions (NW, SE, NE, SW).
		candidates = [Vector3(-260.0, 0.0, -420.0), Vector3(220.0, 0.0, 520.0),
			Vector3(180.0, 0.0, -520.0), Vector3(-260.0, 0.0, 420.0)]
	for point: Vector3 in candidates:
		var chosen: Vector3 = point
		if not is_land_at(chosen.x, chosen.z):
			chosen = _find_land_near(point, 400.0)
		chosen += Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.0, 2.0))
		if not is_land_at(chosen.x, chosen.z):
			chosen = _find_land_near(point, 400.0)
		chosen.y = sample_world_height(chosen.x, chosen.z)
		spawn_points.append(chosen)


func _generate_resources() -> void:
	var total: int = 80
	var density: float = (float(config["wood"]) + float(config["stone"]) + float(config["food"])) / 3.0
	total = clampi(roundi(float(total) * density), 24, 180)
	if is_madagascar():
		total = 160
	for index: int in total:
		var resource: int = _choose_resource_kind()
		var point: Vector3 = _random_resource_point()
		if _near_spawn(point, 18.0 if is_madagascar() else 7.0):
			point += Vector3(18.0, 0.0, 18.0) if is_madagascar() else Vector3(8.0, 0.0, 8.0)
			if is_madagascar() and not is_land_at(point.x, point.z):
				point = _find_land_near(point, 300.0)
		point.y = sample_world_height(point.x, point.z)
		var item: Dictionary = {"kind": resource, "position": point,
			"amount": rng.randi_range(4, 12), "seed": rng.randi()}
		resource_sites.append(item)
		if map_id == 2 and index == int(total / 2.0):
			resource_sites.append({"kind": 3, "position": Vector3(0.0, 0.0, 0.0),
				"amount": rng.randi_range(12, 22), "seed": rng.randi()})
	_add_fixed_landmark_resources()


func _random_resource_point() -> Vector3:
	if not is_madagascar():
		var point: Vector3 = Vector3(rng.randf_range(-MAP_SIZE * 0.46, MAP_SIZE * 0.46),
			0.0, rng.randf_range(-MAP_SIZE * 0.46, MAP_SIZE * 0.46))
		return point
	# Random inside Madagascar land mask; reject sea points.
	for _try: int in 40:
		var px: float = rng.randf_range(-MADAGASCAR_ISLAND_HALF_W * 0.95, MADAGASCAR_ISLAND_HALF_W * 0.95)
		var pz: float = rng.randf_range(-MADAGASCAR_ISLAND_HALF_H * 0.96, MADAGASCAR_ISLAND_HALF_H * 0.96)
		if _madagascar_land(px, pz) > 0.06:
			# Avoid placing over fixed landmark cores.
			if _near_fixed_landmark(Vector2(px, pz), 90.0):
				continue
			return Vector3(px, 0.0, pz)
	return _find_land_near(Vector3(0.0, 0.0, 0.0), 600.0)


func _near_fixed_landmark(pos: Vector2, radius: float) -> bool:
	for peak: Dictionary in _madagascar_peaks():
		var center: Vector2 = peak["pos"] as Vector2
		if pos.distance_squared_to(center) < radius * radius:
			return true
	# also keep distance from iconic tree landmark points
	for p: Vector2 in [Vector2(-430.0, -120.0), Vector2(-380.0, -60.0), Vector2(260.0, 180.0), Vector2(-120.0, -520.0)]:
		if pos.distance_squared_to(p) < radius * radius:
			return true
	return false


func _add_fixed_landmark_resources() -> void:
	if not is_madagascar():
		return
	# Fixed landmark resources (deterministic, always present): mountains as stone/gold, iconic trees as wood.
	var fixed: Array[Dictionary] = [
		{"kind": 1, "position": Vector3(120.0, 0.0, -1180.0), "amount": 18, "seed": 1001, "landmark": "Maromokotro"},
		{"kind": 1, "position": Vector3(-60.0, 0.0, 520.0), "amount": 16, "seed": 1002, "landmark": "Andringitra"},
		{"kind": 1, "position": Vector3(-320.0, 0.0, 620.0), "amount": 14, "seed": 1003, "landmark": "Isalo"},
		{"kind": 4, "position": Vector3(40.0, 0.0, -980.0), "amount": 14, "seed": 1004, "landmark": "Tsaratanana"},
		{"kind": 1, "position": Vector3(-420.0, 0.0, -260.0), "amount": 14, "seed": 1005, "landmark": "TsingyBemaraha"},
		{"kind": 0, "position": Vector3(-430.0, 0.0, -120.0), "amount": 20, "seed": 2001, "landmark": "AvenueDesBaobabs"},
		{"kind": 0, "position": Vector3(-380.0, 0.0, -60.0), "amount": 18, "seed": 2002, "landmark": "BaobabsMorondava"},
		{"kind": 0, "position": Vector3(260.0, 0.0, 180.0), "amount": 20, "seed": 2003, "landmark": "AlaAtsinananaRainforest"},
		{"kind": 0, "position": Vector3(-120.0, 0.0, -520.0), "amount": 16, "seed": 2004, "landmark": "AnkarafantsikaDryForest"},
	]
	for item: Dictionary in fixed:
		var pos: Vector3 = item["position"] as Vector3
		if not is_land_at(pos.x, pos.z):
			pos = _find_land_near(pos, 300.0)
		pos.y = sample_world_height(pos.x, pos.z)
		var fixed_item: Dictionary = item.duplicate(true)
		fixed_item["position"] = pos
		resource_sites.append(fixed_item)


func _choose_resource_kind() -> int:
	var weights: Array[float] = [float(config["wood"]), float(config["stone"]),
		float(config["food"]), float(config["fish"]), float(config["gold"])]
	var sum: float = 0.0
	for weight: float in weights:
		sum += weight
	var roll: float = rng.randf() * sum
	for kind: int in weights.size():
		roll -= weights[kind]
		if roll <= 0.0:
			return kind
	return 0


func _near_spawn(point: Vector3, radius: float) -> bool:
	for spawn: Vector3 in spawn_points:
		if point.distance_squared_to(spawn) < radius * radius:
			return true
	return false


func _find_land_near(point: Vector3, max_radius: float) -> Vector3:
	if is_land_at(point.x, point.z):
		return point
	var step: float = 24.0
	var radius: float = step
	while radius <= max_radius:
		var ring: int = 12
		for i: int in ring:
			var a: float = TAU * float(i) / float(ring)
			var candidate: Vector3 = point + Vector3(cos(a) * radius, 0.0, sin(a) * radius)
			if is_land_at(candidate.x, candidate.z):
				candidate.y = sample_world_height(candidate.x, candidate.z)
				return candidate
		radius += step
	# Fallback: island center.
	var center: Vector3 = Vector3(0.0, 0.0, 0.0)
	center.y = sample_world_height(center.x, center.z)
	return center


func _smooth_noise(point: Vector2) -> float:
	var cell: Vector2 = point.floor()
	var blend: Vector2 = point - cell
	blend = blend * blend * (Vector2.ONE * 3.0 - blend * 2.0)
	var a: float = _hash2(cell)
	var b: float = _hash2(cell + Vector2.RIGHT)
	var c: float = _hash2(cell + Vector2.DOWN)
	var d: float = _hash2(cell + Vector2.ONE)
	return lerpf(lerpf(a, b, blend.x), lerpf(c, d, blend.x), blend.y)


func _hash2(point: Vector2) -> float:
	var value: int = hash(Vector2i(floori(point.x), floori(point.y)) + Vector2i(map_seed, map_id * 197))
	return float(posmod(value, 10000)) / 5000.0 - 1.0


# --- Madagascar (surface only) ------------------------------------------------

## Normalized coords: nx in [-1,1] across island width, nz in [-1,1] north->south.
func _madagascar_norm(world_x: float, world_z: float) -> Vector2:
	return Vector2(world_x / MADAGASCAR_ISLAND_HALF_W, world_z / MADAGASCAR_ISLAND_HALF_H)


## Approximate Madagascar silhouette as a half-width profile over nz (-1 north, +1 south).
## Returns >0 inside land, <=0 in sea. Values are a smooth signed distance estimate.
func _madagascar_land(world_x: float, world_z: float) -> float:
	var p: Vector2 = _madagascar_norm(world_x, world_z)
	var nz: float = p.y
	# Outside vertical bounds quickly becomes sea.
	if absf(nz) > 1.05:
		return -absf(nz) + 1.05
	# Half-width profile (east/west extent from centerline) sampled by latitude.
	# Tuned to resemble Madagascar: broad north, narrow waist, wide south-west, tapered south tip.
	var w: float = 0.18
	if nz < -0.78:
		w = lerpf(0.18, 0.46, inverse_lerp(-1.02, -0.78, nz))
	elif nz < -0.55:
		w = lerpf(0.46, 0.62, inverse_lerp(-0.78, -0.55, nz))
	elif nz < -0.35:
		w = lerpf(0.62, 0.72, inverse_lerp(-0.55, -0.35, nz))
	elif nz < -0.10:
		w = lerpf(0.72, 0.64, inverse_lerp(-0.35, -0.10, nz))
	elif nz < 0.10:
		w = lerpf(0.64, 0.56, inverse_lerp(-0.10, 0.10, nz)) # waist
	elif nz < 0.35:
		w = lerpf(0.56, 0.62, inverse_lerp(0.10, 0.35, nz))
	elif nz < 0.60:
		w = lerpf(0.62, 0.52, inverse_lerp(0.35, 0.60, nz))
	elif nz < 0.82:
		w = lerpf(0.52, 0.30, inverse_lerp(0.60, 0.82, nz))
	else:
		w = lerpf(0.30, 0.06, inverse_lerp(0.82, 1.02, nz))
	# Centerline bends: north leans east, mid west, south slightly east.
	var cx: float = 0.0
	cx += 0.10 * exp(-pow((nz + 0.72) / 0.18, 2.0)) # Cap d'Ambre east
	cx -= 0.08 * exp(-pow((nz + 0.05) / 0.35, 2.0)) # west bulge
	cx += 0.06 * exp(-pow((nz - 0.55) / 0.25, 2.0)) # south-east
	# Coastal noise for natural jagged low-poly shore.
	var shore: float = _smooth_noise(Vector2(p.x * 9.0, nz * 14.0) + Vector2(17.0, 3.0)) * 0.035
	var shore2: float = _smooth_noise(Vector2(p.x * 22.0 + 5.0, nz * 28.0 - 2.0)) * 0.015
	var dx: float = absf(p.x - cx)
	var inside: float = (w + shore + shore2) - dx
	# Soft cap at north/south tips.
	inside -= maxf(0.0, absf(nz) - 0.98) * 2.2
	return inside


func _madagascar_height(world_x: float, world_z: float) -> float:
	var land: float = _madagascar_land(world_x, world_z)
	var p: Vector2 = _madagascar_norm(world_x, world_z)
	if land <= 0.0:
		# Ocean floor slopes down away from shore.
		var depth: float = clampf(-land * 18.0, 0.0, 18.0)
		return SEA_LEVEL - 0.4 - depth
	# Base elevation: central highlands ridge + coastal lowlands.
	var coast: float = clampf(land / 0.12, 0.0, 1.0) # 0 at shore, 1 inland
	var highlands: float = exp(-pow((p.x + 0.05) / 0.28, 2.0)) * exp(-pow((p.y + 0.05) / 0.55, 2.0))
	var east_slope: float = clampf((p.x - (-0.1)) * 1.8, 0.0, 1.0)
	var base: float = 1.2 + highlands * 10.0 + (1.0 - east_slope) * 2.0
	# Broad biome relief.
	var broad: float = _smooth_noise(Vector2(world_x, world_z) / 180.0)
	var detail: float = _smooth_noise(Vector2(world_x + 900.0, world_z - 300.0) / 52.0)
	var relief: float = broad * 2.2 + detail * 0.9
	# Famous fixed mountains (always present).
	var peaks: float = 0.0
	for peak: Dictionary in _madagascar_peaks():
		var center: Vector2 = peak["pos"] as Vector2
		var radius: float = float(peak["radius"])
		var h: float = float(peak["height"])
		var d: float = Vector2(world_x, world_z).distance_to(center)
		if d < radius:
			var t: float = 1.0 - (d / radius)
			t = t * t * (3.0 - 2.0 * t)
			peaks = maxf(peaks, h * t)
	# West/northwest lower plains and basins.
	var west_low: float = clampf((-p.x - 0.15) * 1.4, 0.0, 1.0) * clampf(1.0 - absf(p.y + 0.1), 0.0, 1.0)
	base -= west_low * 2.5
	var height: float = base + relief + peaks
	# Flatten near shore for readable coast.
	height = lerpf(SEA_LEVEL + 0.15, height, clampf(coast, 0.0, 1.0))
	# Keep sea above ocean plane only on actual land.
	return maxf(height, SEA_LEVEL + 0.12)


func _madagascar_peaks() -> Array[Dictionary]:
	# Fixed famous relief/landmarks (positions in world meters, deterministic).
	return [
		{"name": "Maromokotro", "pos": Vector2(120.0, -1180.0), "radius": 180.0, "height": 22.0},
		{"name": "Tsaratanana", "pos": Vector2(40.0, -980.0), "radius": 220.0, "height": 16.0},
		{"name": "Ankaratra", "pos": Vector2(-20.0, 120.0), "radius": 180.0, "height": 14.0},
		{"name": "Andringitra", "pos": Vector2(-60.0, 520.0), "radius": 200.0, "height": 18.0},
		{"name": "Isalo", "pos": Vector2(-320.0, 620.0), "radius": 220.0, "height": 10.0},
		{"name": "TsingyBemaraha", "pos": Vector2(-420.0, -260.0), "radius": 180.0, "height": 8.0},
	]


func madagascar_landmarks() -> Array[Dictionary]:
	# Fixed famous points: mountains + iconic tree areas.
	var landmarks: Array[Dictionary] = []
	for peak: Dictionary in _madagascar_peaks():
		var pos2: Vector2 = peak["pos"] as Vector2
		landmarks.append({"name": str(peak["name"]), "kind": "mountain",
			"position": Vector3(pos2.x, sample_world_height(pos2.x, pos2.y), pos2.y)})
	# Iconic tree landmarks (fixed).
	var tree_landmarks: Array[Dictionary] = [
		{"name": "AvenueDesBaobabs", "pos": Vector2(-430.0, -120.0)},
		{"name": "BaobabsMorondava", "pos": Vector2(-380.0, -60.0)},
		{"name": "AlaAtsinananaRainforest", "pos": Vector2(260.0, 180.0)},
		{"name": "AnkarafantsikaDryForest", "pos": Vector2(-120.0, -520.0)},
	]
	for item: Dictionary in tree_landmarks:
		var p2: Vector2 = item["pos"] as Vector2
		landmarks.append({"name": str(item["name"]), "kind": "tree",
			"position": Vector3(p2.x, sample_world_height(p2.x, p2.y), p2.y)})
	return landmarks
