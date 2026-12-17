class_name PlayerAbility
extends RefCounted

## Capacité active du clan (et seconde capacité de l'Ingénieur) : temps de recharge,
## effets temporaires et pose d'objets. C'est le coeur de l'identité d'un clan.
## Responsabilité unique : dire si la capacité est prête, puis l'appliquer.

enum Kind { FURY, DASH, TURRET, WALL }

const COOLDOWNS: Dictionary = {
	Kind.FURY: 20.0,
	Kind.DASH: 4.0,
	Kind.TURRET: 22.0,
	Kind.WALL: 8.0,
}

## Durées d'effet (s) : FUREUR et DASH sont des effets du joueur, les autres
## la durée de vie de l'objet posé (gérée par Deployable).
const FURY_TIME: float = 6.0
const DASH_TIME: float = 0.2
const FURY_MELEE: float = 1.6
const FURY_SPEED: float = 1.2
const DASH_DISTANCE: float = 300.0

var main: int = Kind.FURY
var secondary: int = -1

var _player: Player = null
var _cool: Dictionary = {}
var _left: Dictionary = {}


func _init(player: Player) -> void:
	_player = player
	reset()


## (Re)construit les capacités du clan : appelé à la création et au changement de clan.
func reset() -> void:
	main = main_for(_player.clan)
	secondary = Kind.WALL if _player.clan == ClanData.Clan.ENGINEER else -1
	_cool = {main: 0.0, secondary: 0.0}
	_left = {}


## Capacité principale : une par clan, pour que l'identité soit immédiate.
static func main_for(clan: int) -> int:
	match clan:
		ClanData.Clan.SCOUT:
			return Kind.DASH
		ClanData.Clan.ENGINEER:
			return Kind.TURRET
		_:
			return Kind.FURY


static func label(kind: int) -> String:
	match kind:
		Kind.FURY:
			return "FUREUR"
		Kind.DASH:
			return "DASH"
		Kind.TURRET:
			return "TOURELLE"
		_:
			return "MUR"


func tick(delta: float) -> void:
	for kind: int in _cool.keys():
		_cool[kind] = maxf(float(_cool[kind]) - delta, 0.0)
	for kind: int in _left.keys():
		var left: float = float(_left[kind]) - delta
		_left[kind] = left
		if left <= 0.0:
			_end(kind)


## Fin d'un effet temporaire (retour à la normale).
func _end(kind: int) -> void:
	_left.erase(kind)
	if kind == Kind.FURY:
		_player.visuals.set_scale_factor(1.0)


func remaining(kind: int) -> float:
	return float(_cool.get(kind, 0.0))


func is_ready(slot: int) -> bool:
	var kind: int = kind_at(slot)
	return kind >= 0 and remaining(kind) <= 0.0


func kind_at(slot: int) -> int:
	return main if slot == 0 else secondary


## Vitesse finale du personnage : le dash est prioritaire, sinon la marche
## (vitesse du clan × terrain × bonus de la FUREUR).
func movement_velocity(direction: Vector2, base_speed: float, terrain: float) -> Vector2:
	var dash: Vector2 = dash_velocity(direction)
	if dash != Vector2.ZERO:
		return dash
	return direction * base_speed * terrain * speed_multiplier()


## Multiplicateur de vitesse : la FUREUR fait avancer plus vite.
func speed_multiplier() -> float:
	return FURY_SPEED if float(_left.get(Kind.FURY, 0.0)) > 0.0 else 1.0


## Multiplicateur de dégâts de mêlée : la FUREUR frappe plus fort.
func melee_multiplier() -> float:
	return FURY_MELEE if float(_left.get(Kind.FURY, 0.0)) > 0.0 else 1.0


## Vitesse imposée pendant le DASH (ZERO quand aucun dash n'est en cours).
func dash_velocity(direction: Vector2) -> Vector2:
	if float(_left.get(Kind.DASH, 0.0)) <= 0.0:
		return Vector2.ZERO
	var dir: Vector2 = direction if direction.length() > 0.05 else _player.aim_dir
	return dir.normalized() * (DASH_DISTANCE / DASH_TIME)


## Déclenche la capacité de l'emplacement (0 = principale, 1 = secondaire).
func cast(slot: int) -> bool:
	var kind: int = kind_at(slot)
	if kind < 0 or _player.state != Player.State.ALIVE or not is_ready(slot):
		return false
	_cool[kind] = float(COOLDOWNS[kind])
	match kind:
		Kind.FURY:
			_left[kind] = FURY_TIME
			_player.visuals.set_scale_factor(1.15)
			PlayerWorld.popup(_player, "FUREUR !", Color(1.0, 0.55, 0.25))
		Kind.DASH:
			_left[kind] = DASH_TIME
			PlayerWorld.pulse(_player, _player.global_position, Color(0.7, 1.0, 0.6), 30.0)
		_:
			PlayerWorld.deploy(_player, kind, _player.aim_dir)
	PlayerWorld.shake(_player, 0.9)
	return true
