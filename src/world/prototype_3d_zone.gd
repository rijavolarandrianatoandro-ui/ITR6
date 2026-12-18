class_name Prototype3DZone
extends RefCounted

## Anneau rouge 3D, rétrécissement du cercle et dégâts à l'extérieur.

const GRACE: float = 60.0
const DURATION: float = 210.0
const START_RADIUS: float = 34.0
const MIN_RADIUS: float = 4.0

var radius: float = START_RADIUS
var _world: Prototype3D = null
var _elapsed: float = 0.0
var _damage_timer: float = 1.0
var _ring: MeshInstance3D = null


func setup(owner_world: Prototype3D) -> void:
	_world = owner_world
	_ring = MeshInstance3D.new()
	_ring.name = "ShrinkingZone"
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.97
	torus.outer_radius = 1.0
	torus.ring_segments = 96
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.2, 0.2, 0.72)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	torus.material = material
	_ring.mesh = torus
	_ring.position.y = 0.14
	_world.add_child(_ring)
	_update_ring()


func tick(delta: float) -> void:
	_elapsed += delta
	_damage_timer -= delta
	var progress: float = clampf((_elapsed - GRACE) / DURATION, 0.0, 1.0)
	radius = lerpf(START_RADIUS, MIN_RADIUS, progress)
	_update_ring()
	if _damage_timer <= 0.0:
		_damage_timer = 1.0
		_damage_outside()


func _update_ring() -> void:
	if _ring != null:
		_ring.scale = Vector3(radius, 1.0, radius)


func _damage_outside() -> void:
	for node: Node in _world.get_tree().get_nodes_in_group("prototype_damageable"):
		var actor: Prototype3DActor = node as Prototype3DActor
		if actor == null or not actor.alive:
			continue
		var horizontal: Vector2 = Vector2(actor.global_position.x, actor.global_position.z)
		if horizontal.length() > radius:
			actor.take_damage(8.0)
