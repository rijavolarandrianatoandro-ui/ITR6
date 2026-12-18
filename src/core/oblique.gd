class_name Oblique
extends RefCounted

## Vue oblique « 45 degrés » : le monde est vu d'un peu plus haut, comme dans Polytopia.
## L'écrasement est obtenu par un zoom non uniforme de la caméra (cos 45°), donc tous
## les éléments posés au sol deviennent naturellement des ellipses.
## Responsabilité unique : ces deux constantes et la conversion des repères.

## Angle de rotation de la vue, pour afficher la carte en diagonale isométrique.
const CAMERA_ANGLE: float = PI / 4.0
## Écrasement vertical de la vue (cos 45° ≈ 0.707, arrondi à 0.72).
const SQUASH: float = 0.72
## Facteur inverse : à appliquer aux corps pour qu'ils restent droits à l'écran.
const UPRIGHT: float = 1.0 / SQUASH
## Inclinaison maximale du corps quand le personnage accélère (radians).
const LEAN: float = 0.1


## Zoom de caméra correspondant à la vue oblique (le zoom X reste la référence).
static func zoom(base: float) -> Vector2:
	return Vector2(base, base * SQUASH)


## Écrasement à appliquer à un noeud pour que son dessin reste droit à l'écran.
static func upright_scale() -> Vector2:
	return Vector2(1.0, UPRIGHT)


## Dressé : annule l'écrasement du sol pour un élément qui doit rester vertical
## (corps, arbre, tourelle). Les éléments couchés au sol ne l'appellent pas.
static func upright(item: CanvasItem) -> void:
	if item != null:
		item.scale = Vector2(1.0, UPRIGHT)


## Direction de déplacement vue à l'écran (plus plate que dans le monde).
static func flatten(direction: Vector2) -> Vector2:
	return Vector2(direction.x, direction.y * SQUASH)
