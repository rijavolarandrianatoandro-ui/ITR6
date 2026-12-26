class_name Prototype3DResource
extends StaticBody3D

## Ressource récoltable (collision/vie) sans modèle 3D ajouté.
## Les décors low-poly/modèles ont été retirés sur demande (hors personnages).

enum Kind { TREE, ROCK }

var kind: int = Kind.TREE
var hp: float = 45.0
var max_hp: float = 45.0
var world: Prototype3D = null
var _visual: Node3D = null


func setup(owner_world: Prototype3D, type: int) -> void:
	world = owner_world
	kind = type
	max_hp = 45.0 if kind == Kind.TREE else 70.0
	hp = max_hp
	collision_layer = 4
	collision_mask = 0
	add_to_group("prototype_resource")
	# Aucun visuel/modèle low-poly : ressource logique (récolte) uniquement.
	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.9 if kind == Kind.TREE else 1.05
	shape.height = 2.8 if kind == Kind.TREE else 1.8
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	add_child(collider)


func take_damage(amount: float, from: Node = null) -> void:
	hp -= amount
	Sfx.play(Sfx.Sound.CHOP_WOOD if kind == Kind.TREE else Sfx.Sound.HIT_STONE)
	if _visual != null:
		_visual.scale = Vector3.ONE * (0.92 if fposmod(hp, 2.0) < 1.0 else 1.0)
	if hp > 0.0:
		return
	world.effects.pulse(global_position, Color(0.55, 0.9, 0.4) if kind == Kind.TREE \
		else Color(0.75, 0.8, 0.9), 1.8)
	var wood_gain: int = 10 if kind == Kind.TREE else 0
	var stone_gain: int = 8 if kind == Kind.ROCK else 0
	world.effects.popup(global_position, "+%d B" % wood_gain if kind == Kind.TREE else "+%d P" % stone_gain,
		Color(0.8, 1.0, 0.65))
	if from is Prototype3DActor:
		var actor: Prototype3DActor = from as Prototype3DActor
		actor.add_loot(wood_gain, stone_gain)
		actor.gain_xp(PlayerProgress.XP_RESOURCE_DOWN)
	world.remove_resource(self)
	queue_free()
