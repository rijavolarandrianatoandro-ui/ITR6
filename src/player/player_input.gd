class_name PlayerInput
extends RefCounted

## Entrées du joueur local : déplacement, visée (stick droit / souris / aide) et
## actions. Le tir et la récolte restent actifs tant que le bouton est maintenu.
## Responsabilité unique : traduire les entrées en intentions (bouger, tirer, agir).

var aim: PlayerAim = null

var _actor: Player = null


func _init(actor: Player) -> void:
	_actor = actor
	aim = PlayerAim.new(actor)


## Déplacement demandé : clavier, croix, ou stick gauche (actions move_*).
func move_dir() -> Vector2:
	var dir: Vector2 = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down"))
	return dir.limit_length(1.0)


## Tire tant que TIR ou le stick de visée est maintenu ; récolte en continu.
func actions(move: Vector2) -> void:
	aim.firing = Input.is_action_pressed("shoot") or aim.stick_active
	aim.update(move)
	if aim.firing:
		_actor.attack()
	if Input.is_action_just_pressed("action_button"):
		_actor.do_action()
	elif Input.is_action_pressed("action_button"):
		_actor.combat.harvest_nearby()
	if Input.is_action_just_pressed("ability"):
		_actor.cast_ability(0)
	elif Input.is_action_just_pressed("ability_alt"):
		_actor.cast_ability(1)


## Second stick tactile (relâché = ZERO).
func set_aim_stick(direction: Vector2) -> void:
	aim.set_stick(direction)


func release_aim_stick() -> void:
	aim.release_stick()
