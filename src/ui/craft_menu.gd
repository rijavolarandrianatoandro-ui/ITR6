class_name CraftMenu
extends Control

## Panneau de craft rapide (Lance / Arc / Bouclier).
## Ouvert avec le bouton ACTION (quand il n'y a rien à récolter), le bouton CRAFT
## ou la touche C ; fermé avec ANNULER / ESC.

signal craft_requested(item: int)
signal closed()

const ITEMS: Array[int] = [Crafting.Item.SPEAR, Crafting.Item.BOW, Crafting.Item.SHIELD]

@onready var panel: ColorRect = $Panel
@onready var message: Label = $Panel/Message
@onready var close_button: Button = $Panel/CloseButton

var player: Player = null


func _ready() -> void:
	visible = false
	for index: int in ITEMS.size():
		var row: Node = panel.get_node("Recipe%d" % index)
		var button: Button = row.get_node("Craft") as Button
		button.pressed.connect(_on_craft_pressed.bind(ITEMS[index]))
	close_button.pressed.connect(close)


func bind_player(linked_player: Player) -> void:
	player = linked_player
	if visible:
		refresh()


func open_menu() -> void:
	visible = true
	message.text = "Choisis ton équipement."
	message.modulate = Color(0.8, 0.85, 0.95)
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open_menu()


func refresh() -> void:
	if player == null:
		return
	for index: int in ITEMS.size():
		var item: int = ITEMS[index]
		var row: Node = panel.get_node("Recipe%d" % index)
		(row.get_node("Name") as Label).text = Crafting.item_name(item)
		(row.get_node("Desc") as Label).text = Crafting.item_description(item)
		var cost: Dictionary = Crafting.cost(item, player.clan)
		var affordable: bool = player.inventory.can_afford(item)
		var state_text: String = "prêt" if affordable else "ressources manquantes"
		(row.get_node("Cost") as Label).text = "%d bois + %d pierre  (%s)" % [
			int(cost["wood"]), int(cost["stone"]), state_text]
		(row.get_node("Cost") as Label).modulate = Color(0.7, 0.9, 0.7) if affordable \
			else Color(0.95, 0.6, 0.55)
		var button: Button = row.get_node("Craft") as Button
		# Le bouton reste cliquable même sans ressources : le clic affiche le manque.
		button.disabled = false
		button.modulate = Color(1, 1, 1) if affordable else Color(0.55, 0.55, 0.62)
		if item == Crafting.Item.SHIELD and player.health.has_shield:
			button.text = "AMÉLIORER"
		else:
			button.text = "FABRIQUER"


func _on_craft_pressed(item: int) -> void:
	if player == null:
		return
	if player.craft(item):
		message.text = "%s fabriqué !" % Crafting.item_name(item)
		message.modulate = Color(0.6, 0.95, 0.6)
	else:
		message.text = "Ressources insuffisantes : %s" % Crafting.cost_text(item, player.clan)
		message.modulate = Color(0.95, 0.55, 0.5)
	refresh()
	craft_requested.emit(item)
