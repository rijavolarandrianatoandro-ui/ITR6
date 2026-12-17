class_name BotAbility
extends RefCounted

## Choix d'usage de la capacité de clan par un bot : il la garde pour le bon moment
## (le dash pour se rapprocher, la fureur et la tourelle quand l'ennemi est proche).
## Responsabilité unique : décider quand un bot déclenche sa capacité.

const RETRY_DELAY: float = 0.8
const FURY_RANGE: float = 90.0
const DASH_RANGE: float = 140.0
const TURRET_RANGE: float = 280.0

var timer: float = 0.0


func consider(actor: Player, delta: float, target_position: Vector2) -> void:
	timer = maxf(timer - delta, 0.0)
	if timer > 0.0 or not actor.ability.is_ready(0):
		return
	var distance: float = target_position.distance_to(actor.global_position)
	var kind: int = actor.ability.main
	if kind == PlayerAbility.Kind.DASH:
		if distance > DASH_RANGE:
			_cast(actor)
	elif distance < (FURY_RANGE if kind == PlayerAbility.Kind.FURY else TURRET_RANGE):
		_cast(actor)


func _cast(actor: Player) -> void:
	timer = RETRY_DELAY
	actor.cast_ability(0)
