class_name SoftShadow
extends RefCounted

## Ombre portée douce : un disque noir très flou posé sous une entité. Le dégradé est
## calculé en code puis mis en cache par rayon — aucune texture externe.
## Responsabilité unique : fabriquer et poser cette ombre.

const MAX_ALPHA: float = 0.4
const FALLOFF: float = 1.8
const OFFSET: Vector2 = Vector2(3.0, 6.0)

static var _cache: Dictionary = {}


## Pose une ombre sous le noeud donné et renvoie le Sprite2D créé.
## z_as_relative = false : l'ombre reste toujours derrière les entités de la scène.
static func attach(parent: Node2D, radius: float, offset: Vector2 = OFFSET) -> Sprite2D:
	if parent == null:
		return null
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "SoftShadow"
	sprite.texture = texture(radius)
	sprite.position = offset
	sprite.z_index = -1
	sprite.z_as_relative = false
	parent.add_child(sprite)
	return sprite


## Dégradé radial noir (alpha 0 au bord) : c'est ce flou qui rend l'ombre douce.
static func texture(radius: float) -> ImageTexture:
	var key: int = maxi(int(radius), 6)
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var size: int = key * 2
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center: float = float(key)
	for y: int in size:
		for x: int in size:
			var point: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			var ratio: float = clampf(point.distance_to(Vector2(center, center)) / center, 0.0, 1.0)
			var alpha: float = pow(1.0 - ratio, FALLOFF) * MAX_ALPHA
			if alpha > 0.004:
				image.set_pixel(x, y, Color(0.0, 0.0, 0.0, alpha))
	var result: ImageTexture = ImageTexture.create_from_image(image)
	_cache[key] = result
	return result
