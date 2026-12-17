class_name HudPrompts
extends RefCounted

## Messages contextuels du HUD : bandeau de statut selon l'état du joueur, libellé
## du bouton ACTION et ligne d'aide (récolte, craft, mort).
## Responsabilité unique : ces textes, aucune donnée de jeu n'est modifiée ici.

const HARVEST_HINT: String = "ACTION : récolter %s (%d PV)   |   TIR : attaquer   |   ANNULER : fermer"
const CRAFT_HINT: String = "TIR : attaquer   |   Icônes en haut à droite : fabriquer   |   Joystick droit : viser"
const DEAD_HINT: String = "R : rejouer   |   Retour arrière : menu"
const JUMP_STATUS: String = "Appuyez sur ACTION pour sauter en parachute !"

var _status_label: Label = null
var _hint_label: Label = null
var _action_button: Button = null
var _player: Player = null


func setup(hud: GameHud) -> void:
	_status_label = hud.get_node_or_null("StatusLabel") as Label
	_hint_label = hud.get_node_or_null("HintLabel") as Label
	_action_button = hud.get_node_or_null("ActionButton") as Button


## Branche le bandeau de statut sur les changements d'état du joueur.
func bind(player: Player) -> void:
	_player = player
	player.state_changed.connect(state_changed)
	state_changed(player.state)


func set_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text


func hint(text: String) -> void:
	if _hint_label != null:
		_hint_label.text = text


## En phase de jeu, le bandeau de statut est vidé.
func phase_changed(new_phase: int) -> void:
	if new_phase == World.Phase.PLAY:
		set_status("")


func state_changed(new_state: int) -> void:
	match new_state:
		Player.State.IN_PLANE:
			set_status(JUMP_STATUS)
		Player.State.FALLING:
			set_status("Chute libre...")
		Player.State.ALIVE:
			set_status("")


## Peint le bouton ACTION et la ligne d'aide selon l'état et l'environnement.
func paint(player: Player) -> void:
	if _action_button == null:
		return
	match player.state:
		Player.State.IN_PLANE:
			_action_button.text = "SAUTER"
		Player.State.FALLING:
			_action_button.text = "..."
		Player.State.ALIVE:
			var resource: InteractableResource = player.nearby_resource()
			if resource != null:
				_action_button.text = "RÉCOLTER"
				hint(HARVEST_HINT % [resource.display_name(), int(ceil(resource.health))])
			else:
				_action_button.text = "CRAFT"
				hint(CRAFT_HINT)
		Player.State.DEAD:
			hint(DEAD_HINT)
