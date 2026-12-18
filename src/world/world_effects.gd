class_name WorldEffects
extends RefCounted

## Effets visuels ponctuels de la scène : cercle qui s'agrandit en s'effaçant
## (impacts, atterrissages, destructions) et texte flottant (butin, dégâts).
## Responsabilité unique : ces deux animations, aucune règle de jeu.

const RING_SEGMENTS: int = 20
const RING_RADIUS: float = 10.0
const RING_WIDTH: float = 3.0
const RING_DURATION: float = 0.3
const TEXT_FONT_SIZE: int = 13
const TEXT_RISE: float = 36.0
const TEXT_DURATION: float = 0.7

var _world: World = null


func setup(world: World) -> void:
	_world = world


## Anneau qui s'agrandit puis disparaît.
func pulse(world_position: Vector2, color: Color, radius: float) -> void:
	if _world == null or _world.entity_root == null:
		return
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(RING_SEGMENTS):
		var angle: float = TAU * float(i) / float(RING_SEGMENTS)
		points.append(Vector2(cos(angle), sin(angle)) * RING_RADIUS)
	var ring: Line2D = Line2D.new()
	ring.points = points
	ring.closed = true
	ring.width = RING_WIDTH
	ring.antialiased = true
	ring.default_color = color
	ring.z_index = 5
	_world.entity_root.add_child(ring)
	ring.global_position = world_position
	var tween: Tween = _world.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * maxf(radius / RING_RADIUS, 1.0), RING_DURATION)
	tween.tween_property(ring, "modulate:a", 0.0, RING_DURATION + 0.02)
	tween.chain().tween_callback(ring.queue_free)


## Texte qui monte et s'efface (ex. « +6 bois »).
func popup(world_position: Vector2, text: String, color: Color) -> void:
	if _world == null or _world.entity_root == null:
		return
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", TEXT_FONT_SIZE)
	label.modulate = color
	label.z_index = 20
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world.entity_root.add_child(label)
	Oblique.upright(label)
	label.global_position = world_position
	var tween: Tween = _world.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position", world_position + Vector2(0.0, -TEXT_RISE),
		TEXT_DURATION)
	tween.tween_property(label, "modulate:a", 0.0, TEXT_DURATION + 0.05)
	tween.chain().tween_callback(label.queue_free)
