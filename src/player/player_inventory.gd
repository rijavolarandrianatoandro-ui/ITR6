class_name PlayerInventory
extends RefCounted

## Inventaire et craft d'un personnage : bois, pierre et arme équipée.
## Responsabilité unique : compter les ressources et fabriquer les recettes.

var wood: int = 0
var stone: int = 0
var weapon: int = Crafting.Weapon.FISTS

var _player: Player = null


func _init(player: Player) -> void:
	_player = player


## Butin reçu d'une ressource détruite.
func add_loot(wood_amount: int, stone_amount: int) -> void:
	wood += wood_amount
	stone += stone_amount
	_player.inventory_changed.emit(wood, stone)
	var text: String = ""
	if wood_amount > 0:
		text = "+%d bois" % wood_amount
	elif stone_amount > 0:
		text = "+%d pierre" % stone_amount
	if text != "":
		PlayerWorld.popup(_player, text, Color(0.95, 0.9, 0.55))


func can_afford(item: int) -> bool:
	return Crafting.can_afford(item, _player.clan, wood, stone)


## Fabrique une recette et l'équipe. Renvoie faux si les ressources manquent.
func craft(item: int) -> bool:
	if _player.state == Player.State.DEAD or not can_afford(item):
		return false
	var cost: Dictionary = Crafting.cost(item, _player.clan)
	wood -= int(cost["wood"])
	stone -= int(cost["stone"])
	if item == Crafting.Item.SHIELD:
		_player.health.equip_shield(Crafting.SHIELD_BONUS_HP)
	else:
		weapon = Crafting.weapon_for_item(item)
		_player.weapon_changed.emit(weapon)
		_player.visuals.refresh_weapon()
	_player.inventory_changed.emit(wood, stone)
	_player.stats_changed.emit()
	_player.hud_refresh()
	return true
