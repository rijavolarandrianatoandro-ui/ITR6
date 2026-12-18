class_name Prototype3DEffects
extends RefCounted

## Effets de combat 3D : anneaux au sol, textes flottants et flash de dégât.

const RING_TIME: float = 0.34
const POPUP_TIME: float = 0.72

var world: Prototype3D = null


func setup(owner_world: Prototype3D) -> void:
	world = owner_world


func pulse(at: Vector3, tint: Color, radius: float = 1.6) -> void:
	if world == null:
		return
	var ring: MeshInstance3D = MeshInstance3D.new()
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = 0.82
	mesh.outer_radius = 1.0
	mesh.ring_segments = 24
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	ring.mesh = mesh
	ring.position = at + Vector3.UP * 0.12
	ring.scale = Vector3(0.15, 1.0, 0.15)
	world.add_child(ring)
	var tween: Tween = world.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(radius, 1.0, radius), RING_TIME)
	tween.tween_property(ring, "transparency", 1.0, RING_TIME)
	tween.chain().tween_callback(ring.queue_free)


func popup(at: Vector3, message: String, tint: Color) -> void:
	if world == null:
		return
	var label: Label3D = Label3D.new()
	label.text = message
	label.font_size = 32
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = tint
	label.position = at + Vector3.UP * 1.8
	world.add_child(label)
	var tween: Tween = world.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 1.0, POPUP_TIME)
	tween.tween_property(label, "modulate:a", 0.0, POPUP_TIME)
	tween.chain().tween_callback(label.queue_free)


func hit(actor: Prototype3DActor, damage: float) -> void:
	pulse(actor.global_position, Color(1.0, 0.24, 0.18), 1.2)
	popup(actor.global_position, "-%d" % int(roundf(damage)), Color(1.0, 0.75, 0.65))
	if world != null:
		world.add_camera_shake(0.22)
