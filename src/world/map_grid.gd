class_name MapGrid
extends RefCounted

## Grille dessinée par-dessus la texture de la carte : une ligne verticale et une
## horizontale par frontière de tuile. Responsabilité unique : ce rendu de grille
## (les couleurs des biomes viennent de la texture, pas d'ici).

const GRID_COLOR: Color = Color(0.0, 0.0, 0.0, 0.07)
const GRID_WIDTH: float = 1.0
const GRID_Z_INDEX: int = -5


## Reconstruit entièrement la grille : anciens traits supprimés, nouveaux ajoutés.
static func build(grid_node: Node2D, tile_count: int, tile_size: int) -> void:
	if grid_node == null:
		return
	for child: Node in grid_node.get_children():
		child.queue_free()
	var extent: float = float(tile_count * tile_size)
	for i: int in range(tile_count + 1):
		var offset: float = float(i * tile_size)
		grid_node.add_child(_new_line(Vector2(offset, 0.0), Vector2(offset, extent)))
		grid_node.add_child(_new_line(Vector2(0.0, offset), Vector2(extent, offset)))


static func _new_line(from: Vector2, to: Vector2) -> Line2D:
	var line: Line2D = Line2D.new()
	line.width = GRID_WIDTH
	line.default_color = GRID_COLOR
	line.antialiased = true
	line.z_index = GRID_Z_INDEX
	line.points = PackedVector2Array([from, to])
	return line
