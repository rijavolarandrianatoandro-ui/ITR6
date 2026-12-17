class_name CraftBarInfo
extends RefCounted

## Petits calculs d'affichage de la barre de craft : texte du coût et état « déjà
## équipé ». Ces fonctions ne touchent aucun noeud.
## Responsabilité unique : traduire l'inventaire en informations affichables.

## « 14 » ou « 21+7 » (bois, puis pierre) avec le coût du clan du joueur.
static func cost_text(player: Player, item: int) -> String:
	var clan: int = player.clan if player != null else ClanData.Clan.WARRIOR
	var cost: Dictionary = Crafting.cost(item, clan)
	if int(cost["stone"]) > 0:
		return "%d+%d" % [int(cost["wood"]), int(cost["stone"])]
	return "%d" % int(cost["wood"])


## Vrai si l'objet est déjà équipé (arme en main ou bouclier porté).
static func is_owned(player: Player, item: int) -> bool:
	if player == null:
		return false
	if item == Crafting.Item.SHIELD:
		return player.health.has_shield
	var weapon: int = Crafting.weapon_for_item(item)
	return weapon != Crafting.Weapon.FISTS and player.inventory.weapon == weapon
