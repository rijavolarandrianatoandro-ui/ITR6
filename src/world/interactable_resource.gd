class_name InteractableResource
extends StaticBody2D

## Ressource destructible de la carte : Arbre (bois) ou Rocher (pierre).
## Formes géométriques uniquement (Polygon2D + Line2D + ColorRect, habillage
## délégué à ResourceVisuals). Responsabilité : points de vie, butin, destruction.

enum Kind { TREE, ROCK }

const KIND_DATA: Dictionary = {
	Kind.TREE: {
		"name": "Arbre",
		"hp": 45.0,
		"wood": 6,
		"stone": 0,
		"size": 26.0,
		"color": Color(0.09, 0.32, 0.14),
		"detail": Color(0.35, 0.24, 0.12),
	},
	Kind.ROCK: {
		"name": "Rocher",
		"hp": 70.0,
		"wood": 0,
		"stone": 5,
		"size": 26.0,
		"color": Color(0.52, 0.52, 0.56),
		"detail": Color(0.72, 0.72, 0.75),
	},
}

signal destroyed(loot: Dictionary, killer: Node)

@export var kind: int = Kind.TREE
@export var net_id: int = -1

var max_hp: float = 60.0
var health: float = 60.0
var is_dead: bool = false
var visuals: ResourceVisuals = null


func _ready() -> void:
	add_to_group(Layers.GROUP_RESOURCE)
	add_to_group(Layers.GROUP_DAMAGEABLE)
	collision_layer = Layers.RESOURCE
	collision_mask = 0
	visuals = ResourceVisuals.new()
	visuals.setup(self)
	_apply_kind()


func _process(delta: float) -> void:
	if visuals != null:
		visuals.process_flash(delta)


## Appelé juste après l'instanciation (avant _ready) pour un arbre ou un rocher donné.
func setup(kind_id: int, id: int) -> void:
	kind = kind_id
	net_id = id
	if is_node_ready():
		_apply_kind()


## Applique les PV du type (arbre ou rocher) puis le rendu correspondant.
func _apply_kind() -> void:
	max_hp = float(data()["hp"])
	health = max_hp
	if visuals != null:
		visuals.apply_kind(kind)


func data() -> Dictionary:
	return KIND_DATA.get(kind, KIND_DATA[Kind.TREE])


func display_name() -> String:
	return String(data()["name"])


func take_damage(amount: float, from: Node = null) -> void:
	if is_dead:
		return
	health -= amount
	if visuals != null:
		visuals.hit()
		visuals.update_health_bar()
	if from is Player:
		var hitter: Player = from as Player
		PlayerWorld.shake(hitter, 0.8)
		if not hitter.is_bot:
			Sfx.play(Sfx.Sound.CHOP_WOOD if kind == Kind.TREE else Sfx.Sound.HIT_STONE)
	if health <= 0.0:
		_destruct(from)


func loot() -> Dictionary:
	var d: Dictionary = data()
	return {
		"wood": int(d["wood"]),
		"stone": int(d["stone"]),
		"resource": display_name(),
	}


func _destruct(killer: Node) -> void:
	if is_dead:
		return
	is_dead = true
	var drop: Dictionary = loot()
	if killer != null and killer.has_method("add_loot"):
		killer.call("add_loot", int(drop["wood"]), int(drop["stone"]))
	destroyed.emit(drop, killer)
	queue_free()
