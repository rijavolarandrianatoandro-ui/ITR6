class_name MapScatter
extends RefCounted

## Tirage de positions valides sur la carte : lieux de spawn sur les terres et
## trajet de l'avion de largage. Responsabilité unique : ces tirages aléatoires
## déterministes (même seed de partie => mêmes positions sur tous les pairs).

const TILE_SIZE: int = WorldMap.TILE_SIZE
const TILE_COUNT: int = WorldMap.TILE_COUNT
const PLANE_MARGIN: float = 600.0
const PLANE_TILT: float = 0.22


## Positions réparties sur les terres (jamais dans l'eau ni dans la roche).
static func random_land_positions(map: WorldMap, count: int, rng: RandomNumberGenerator,
		min_distance: float = 40.0) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var attempts: int = 0
	var max_attempts: int = count * 40 + 200
	while result.size() < count and attempts < max_attempts:
		attempts += 1
		var tile_x: int = rng.randi_range(1, TILE_COUNT - 2)
		var tile_y: int = rng.randi_range(1, TILE_COUNT - 2)
		var biome: int = map.biome_at_tile(tile_x, tile_y)
		if biome == Layers.Biome.WATER or biome == Layers.Biome.ROCK:
			continue
		var pos: Vector2 = map.tile_center(tile_x, tile_y) + Vector2(
			rng.randf_range(-6.0, 6.0), rng.randf_range(-6.0, 6.0))
		if _too_close(result, pos, min_distance):
			continue
		result.append(pos)
	return result


static func _too_close(positions: Array[Vector2], pos: Vector2, min_distance: float) -> bool:
	for other: Vector2 in positions:
		if other.distance_squared_to(pos) < min_distance * min_distance:
			return true
	return false


## Départ de l'avion (hors carte, à l'ouest) et direction presque horizontale.
static func plane_path(map: WorldMap) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = map.seed_value + 4242
	var start_y: float = rng.randf_range(PLANE_MARGIN, float(TILE_COUNT * TILE_SIZE) - PLANE_MARGIN)
	var angle: float = rng.randf_range(-PLANE_TILT, PLANE_TILT)
	return {
		"start": Vector2(-260.0, start_y),
		"direction": Vector2(1.0, angle).normalized(),
	}


## Répartition des biomes (stats de partie).
static func biome_histogram(map: WorldMap) -> Dictionary:
	var counts: Dictionary = {}
	for biome: int in range(4):
		counts[biome] = 0
	for b: int in map.tiles:
		counts[b] = int(counts.get(b, 0)) + 1
	return counts
