class_name PlayerMarker
extends RefCounted

## Repères d'équipe d'un combattant : pastille au-dessus de la tête (vert = soi-même,
## rouge = ennemi) et teinte de l'étiquette de nom.
## Responsabilité unique : rendre lisible qui est allié et qui est ennemi.

const MINE: Color = Color(0.45, 1.0, 0.5)
const ENEMY: Color = Color(1.0, 0.35, 0.32)

var _dot: Polygon2D = null
var _tag: Label = null


func setup(actor: Player) -> void:
	var visual: Node2D = actor.get_node_or_null("Visual") as Node2D
	if visual != null:
		_dot = visual.get_node_or_null("TeamDot") as Polygon2D
	_tag = actor.get_node_or_null("NameTag") as Label


## Recalcule les repères (appelé à la création et quand le clan change).
func refresh(actor: Player) -> void:
	var mine: bool = not actor.is_bot and actor.peer_id == NetworkManager.local_id()
	if _dot != null:
		_dot.color = MINE if mine else ENEMY
	if _tag != null:
		_tag.modulate = Color(0.78, 1.0, 0.8) if mine else Color(1.0, 0.62, 0.58)
