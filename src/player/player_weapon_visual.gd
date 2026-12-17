class_name PlayerWeaponVisual
extends RefCounted

## Rendu de l'arme tenue : une silhouette géométrique différente par type d'arme,
## pour qu'on identifie l'équipement d'un combattant en une fraction de seconde.
## Responsabilité unique : dessiner la lance, l'arc ou les poings.

var _line: Line2D = null


func setup(actor: Player) -> void:
	var visual: Node2D = actor.get_node_or_null("Visual") as Node2D
	if visual != null:
		_line = visual.get_node_or_null("WeaponLine") as Line2D


func set_visible(value: bool) -> void:
	if _line != null:
		_line.visible = value


## accent_color : couleur de repli quand l'arme n'a pas la sienne (les poings).
func refresh(weapon: int, accent_color: Color) -> void:
	if _line == null:
		return
	match weapon:
		Crafting.Weapon.SPEAR:
			_line.points = PackedVector2Array([Vector2(10.0, 0.0), Vector2(44.0, 0.0)])
			_line.width = 5.0
			_line.default_color = Color(0.62, 0.42, 0.18)
		Crafting.Weapon.BOW:
			_line.points = PackedVector2Array([
				Vector2(14.0, -15.0), Vector2(24.0, 0.0), Vector2(14.0, 15.0)])
			_line.width = 4.0
			_line.default_color = Color(0.85, 0.7, 0.3)
		_:
			_line.points = PackedVector2Array([
				Vector2(12.0, -6.0), Vector2(20.0, 0.0), Vector2(12.0, 6.0)])
			_line.width = 4.0
			_line.default_color = accent_color
