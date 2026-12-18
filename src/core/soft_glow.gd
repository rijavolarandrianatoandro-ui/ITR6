class_name SoftGlow
extends RefCounted

## Halo lumineux doux : un disque coloré au dégradé radial, en mélange additif, posé
## derrière une entité pour la faire rayonner (Glow du WorldEnvironment).
## Responsabilité unique : fabriquer et poser ce halo.

const FALLOFF: float = 2.2
const ALPHA: float = 0.5

static var _cache: Dictionary = {}


## Pose un halo derrière le noeud donné et renvoie le Sprite2D créé.
static func attach(parent: Node2D, radius: float, color: Color) -> Sprite2D:
	if parent == null:
		return null
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "SoftGlow"
	sprite.texture = texture(radius, color)
	sprite.z_index = -1
	sprite.z_as_relative = false
	sprite.material = additive()
	parent.add_child(sprite)
	return sprite


static func texture(radius: float, color: Color) -> ImageTexture:
	var key: String = "%d_%s" % [int(radius), color.to_html(false)]
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var size: int = maxi(int(radius) * 2, 8)
	var half: float = float(size) * 0.5
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y: int in size:
		for x: int in size:
			var point: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			var ratio: float = clampf(point.distance_to(Vector2(half, half)) / half, 0.0, 1.0)
			var alpha: float = pow(1.0 - ratio, FALLOFF) * ALPHA
			if alpha > 0.004:
				image.set_pixel(x, y, Color(color.r, color.g, color.b, alpha))
	var result: ImageTexture = ImageTexture.create_from_image(image)
	_cache[key] = result
	return result


## Mélange additif : le halo ajoute de la lumière au lieu de masquer le fond.
static func additive() -> CanvasItemMaterial:
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return material


## Change la couleur du halo existant (changement de clan).
static func recolor(sprite: Sprite2D, radius: float, color: Color) -> void:
	if sprite != null:
		sprite.texture = texture(radius, color)
