class_name WorldMap
extends Node2D

## Carte immense générée procéduralement : grille de 150 x 150 tuiles carrées,
## 4 biomes colorés (style grille / Polytopia). Une seule texture générée
## (1 pixel = 1 tuile, filtre NEAREST) + une grille de Line2D.
## Responsabilité : générer le relief et répondre aux questions de terrain.

const TILE_COUNT: int = 150
const TILE_SIZE: int = 32

const WATER_LEVEL: float = 0.36
const SAND_LEVEL: float = 0.42
const ROCK_LEVEL: float = 0.70
const EDGE_MARGIN: int = 7
const EDGE_STEP: float = 0.05
const DETAIL_STRENGTH: float = 0.05

## Octets de biome, indexés y * TILE_COUNT + x.
var tiles: PackedByteArray = PackedByteArray()
var seed_value: int = 0
var is_generated: bool = false

var terrain: Sprite2D = null
var grid: Node2D = null


func _ready() -> void:
	_ensure_children()


func map_size_px() -> Vector2:
	return Vector2(float(TILE_COUNT * TILE_SIZE), float(TILE_COUNT * TILE_SIZE))


## Génère relief, biomes et texture : même seed => carte identique sur tous les pairs.
func generate(p_seed: int) -> void:
	_ensure_children()
	seed_value = p_seed
	var elevation: FastNoiseLite = FastNoiseLite.new()
	elevation.seed = p_seed
	elevation.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	elevation.frequency = 0.028
	elevation.fractal_octaves = 4
	var detail: FastNoiseLite = FastNoiseLite.new()
	detail.seed = p_seed + 7919
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail.frequency = 0.11
	tiles = PackedByteArray()
	tiles.resize(TILE_COUNT * TILE_COUNT)
	var image: Image = Image.create_empty(TILE_COUNT, TILE_COUNT, false, Image.FORMAT_RGB8)
	for ty: int in range(TILE_COUNT):
		for tx: int in range(TILE_COUNT):
			var biome: int = _pick_biome(_value_at(elevation, detail, tx, ty))
			tiles[ty * TILE_COUNT + tx] = biome
			image.set_pixel(tx, ty, Layers.biome_color(biome))
	_apply_texture(image)
	MapGrid.build(grid, TILE_COUNT, TILE_SIZE)
	is_generated = true


## Altitude d'une tuile : relief + détail, avec les bords de la carte noyés (océan).
func _value_at(elevation: FastNoiseLite, detail: FastNoiseLite, tx: int, ty: int) -> float:
	var value: float = (elevation.get_noise_2d(float(tx), float(ty)) + 1.0) * 0.5
	value += detail.get_noise_2d(float(tx), float(ty)) * DETAIL_STRENGTH
	var edge: int = mini(mini(tx, TILE_COUNT - 1 - tx), mini(ty, TILE_COUNT - 1 - ty))
	if edge < EDGE_MARGIN:
		value -= float(EDGE_MARGIN - edge) * EDGE_STEP
	return value


func _pick_biome(value: float) -> int:
	if value < WATER_LEVEL:
		return Layers.Biome.WATER
	if value < SAND_LEVEL:
		return Layers.Biome.SAND
	if value > ROCK_LEVEL:
		return Layers.Biome.ROCK
	return Layers.Biome.GRASS


func _apply_texture(image: Image) -> void:
	terrain.texture = ImageTexture.create_from_image(image)
	terrain.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	terrain.centered = false
	terrain.position = Vector2.ZERO
	terrain.scale = Vector2(float(TILE_SIZE), float(TILE_SIZE))
	terrain.z_index = -10


## La carte fonctionne aussi hors de world.tscn : les enfants sont créés au besoin.
func _ensure_children() -> void:
	if terrain == null:
		terrain = get_node_or_null("Terrain") as Sprite2D
	if terrain == null:
		terrain = Sprite2D.new()
		terrain.name = "Terrain"
		add_child(terrain)
	if grid == null:
		grid = get_node_or_null("Grid") as Node2D
	if grid == null:
		grid = Node2D.new()
		grid.name = "Grid"
		add_child(grid)


# ------------------------------------------------------------------ Interrogation

func biome_at_tile(tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= TILE_COUNT or ty >= TILE_COUNT:
		return Layers.Biome.WATER
	return int(tiles[ty * TILE_COUNT + tx])


func biome_at_world(world_pos: Vector2) -> int:
	return biome_at_tile(int(floor(world_pos.x / float(TILE_SIZE))),
		int(floor(world_pos.y / float(TILE_SIZE))))


func speed_multiplier_at(world_pos: Vector2) -> float:
	return Layers.biome_speed(biome_at_world(world_pos))


func is_land(world_pos: Vector2) -> bool:
	return biome_at_world(world_pos) != Layers.Biome.WATER


func tile_center(tx: int, ty: int) -> Vector2:
	var half: float = float(TILE_SIZE) * 0.5
	return Vector2(float(tx) * float(TILE_SIZE) + half, float(ty) * float(TILE_SIZE) + half)


# ------------------------------------------------------------------ Placement (délégué)

func random_land_positions(count: int, rng: RandomNumberGenerator,
		min_distance: float = 40.0) -> Array[Vector2]:
	return MapScatter.random_land_positions(self, count, rng, min_distance)


func biome_histogram() -> Dictionary:
	return MapScatter.biome_histogram(self)


func plane_path() -> Dictionary:
	return MapScatter.plane_path(self)
