class_name PlayerAnim
extends RefCounted

## Animations procédurales du personnage : il respire au repos, s'incline quand il
## accélère et encaisse un recul fluide quand il frappe ou qu'il est touché.
## Responsabilité unique : calculer les transformations du corps, jamais les dessiner.

const BREATH_SPEED: float = 2.0
const BREATH_AMOUNT: float = 0.018
const LEAN_DISTANCE: float = 4.0
const RECOIL_SPEED: float = 9.0
const RECOIL_MAX: float = 7.0
const FLASH_SPEED: float = 4.0

var _player: Player = null
var _visual: Node2D = null
var _time: float = 0.0
var _recoil: float = 0.0
var _flash: float = 0.0
var _base_scale: float = 1.0


func _init(player: Player) -> void:
	_player = player


func setup(visual: Node2D) -> void:
	_visual = visual


## Recul : appelé par le combat (coup porté, tir) et par les dégâts subis.
func recoil(strength: float = 1.0) -> void:
	_recoil = minf(_recoil + RECOIL_MAX * strength, RECOIL_MAX)


## Flash blanc d'impact : le corps dépasse le blanc et rayonne avec le Glow.
func trigger_flash() -> void:
	_flash = 1.0


## Applique respiration, inclinaison et recul au corps du personnage.
func tick(delta: float) -> void:
	if _visual == null or _player.state == Player.State.DEAD:
		return
	_time += delta
	_flash = maxf(_flash - delta * FLASH_SPEED, 0.0)
	if _flash > 0.0:
		var boost: float = 1.0 + _flash * 0.9
		_visual.modulate = Color(boost, boost, boost)
	elif _visual.modulate != Color.WHITE:
		_visual.modulate = Color.WHITE
	var speed: float = _player.velocity.length()
	var moving: float = clampf(speed / maxf(_player.speed, 1.0), 0.0, 1.0)
	var breath: float = 1.0
	if moving < 0.05:
		breath = 1.0 + sin(_time * BREATH_SPEED) * BREATH_AMOUNT
	_recoil = maxf(_recoil - delta * RECOIL_SPEED * _recoil, 0.0)
	var aim: Vector2 = _player.aim_dir
	_visual.scale = Vector2.ONE * _base_scale * breath
	_visual.rotation = clampf(moving, 0.0, 1.0) * Oblique.LEAN * signf(aim.x if aim.x != 0.0 else 1.0)
	_visual.position = -aim * _recoil
	if moving > 0.05:
		_visual.position += _player.velocity.normalized() * LEAN_DISTANCE * moving


## Facteur d'échelle imposé par la phase de largage (le parachutiste rétrécit).
func set_base_scale(value: float) -> void:
	_base_scale = value
