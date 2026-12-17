class_name PlayerHealth
extends RefCounted

## Points de vie, bouclier et mort d'un personnage.
## Responsabilité unique : encaisser les dégâts et prévenir le propriétaire.

var hp: float = 120.0
var max_hp: float = 120.0
var shield: float = 0.0
var has_shield: bool = false

var _player: Player = null


func _init(player: Player) -> void:
	_player = player


## Applique les PV maximum du clan (utilisé à la création et au changement de clan).
func apply_stats(max_hp_value: float) -> void:
	max_hp = max_hp_value
	hp = max_hp


## Bouclier d'écorce : +PV max, points de bouclier, rendu visible.
func equip_shield(bonus: float) -> void:
	has_shield = true
	shield = maxf(shield, bonus)
	max_hp += bonus
	hp = minf(hp + bonus, max_hp)
	_player.visuals.set_shield_visible(true)


func take_damage(amount: float, from: Node) -> void:
	if _player.state == Player.State.DEAD or amount <= 0.0:
		return
	_player.visuals.trigger_flash()
	if shield > 0.0:
		var absorbed: float = minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
		if shield <= 0.0:
			has_shield = false
			_player.visuals.set_shield_visible(false)
	if amount > 0.0:
		hp -= amount
		PlayerWorld.popup(_player, "-%d" % int(round(amount)), Color(1.0, 0.5, 0.4))
		if hp <= 0.0:
			hp = 0.0
			_die(from)
	refresh()


func refresh() -> void:
	_player.visuals.refresh_health()
	_player.health_changed.emit(hp, max_hp, shield)


func _die(from: Node) -> void:
	if _player.state == Player.State.DEAD:
		return
	_player.state = Player.State.DEAD
	_player.velocity = Vector2.ZERO
	_player.visuals.show_dead()
	_player.collision_layer = 0
	if from is Player and not (from as Player).is_bot:
		var killer: Player = from as Player
		killer.kills += 1
		killer.stats_changed.emit()
	refresh()
	_player.notify_state_changed()
	_player.notify_died()
