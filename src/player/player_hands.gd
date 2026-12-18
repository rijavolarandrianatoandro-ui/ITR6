class_name PlayerHands
extends RefCounted

## Deux mains flottantes qui tiennent l'arme : de petits disques colorés devant le
## personnage, qui accompagnent le recul et battent doucement au repos.
## Responsabilité unique : poser et animer ces deux mains.

const RADIUS: float = 4.5
const FORWARD: float = 13.0
const SPREAD: float = 6.0
const BOB_SPEED: float = 3.0
const BOB_AMOUNT: float = 1.6
const RECOIL_MAX: float = 5.0

var _left: Polygon2D = null
var _right: Polygon2D = null
var _time: float = 0.0
var _recoil: float = 0.0


## Crée les deux mains dans le repère de visée (elles tournent avec l'arme).
func setup(rig: Node2D, color: Color) -> void:
	if rig == null:
		return
	_left = _hand(color)
	_right = _hand(color)
	rig.add_child(_left)
	rig.add_child(_right)
	paint(color)


func paint(color: Color) -> void:
	if _left != null:
		_left.color = color
	if _right != null:
		_right.color = color


func recoil(strength: float = 1.0) -> void:
	_recoil = minf(_recoil + RECOIL_MAX * strength, RECOIL_MAX)


func tick(delta: float) -> void:
	if _left == null or _right == null:
		return
	_time += delta
	_recoil = maxf(_recoil - delta * 12.0 * _recoil, 0.0)
	var bob: float = sin(_time * BOB_SPEED) * BOB_AMOUNT
	var forward: float = FORWARD - _recoil
	_right.position = Vector2(forward, SPREAD * 0.35 + bob * 0.5)
	_left.position = Vector2(forward * 0.55, -SPREAD + bob * 0.5)


## Un disque : le bout des doigts, dessiné en polygone (aucun asset).
func _hand(color: Color) -> Polygon2D:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 10:
		var angle: float = TAU * float(i) / 10.0
		points.append(Vector2(cos(angle), sin(angle)) * RADIUS)
	var hand: Polygon2D = Polygon2D.new()
	hand.polygon = points
	hand.color = color
	hand.z_index = 2
	return hand
