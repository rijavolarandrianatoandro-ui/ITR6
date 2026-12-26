class_name CharacterAnimationCatalog
extends RefCounted

const CATEGORY_ARCHER: StringName = &"archer"
const CATEGORY_GUERIER: StringName = &"guerier"
const CATEGORY_MALE: StringName = &"male"

const MODEL_PATHS: Dictionary = {
	CATEGORY_ARCHER: "res://Assets/toamasina_archer.glb",
	CATEGORY_GUERIER: "res://Assets/toamasina_guerrier.glb",
	CATEGORY_MALE: "res://Assets/Villageois.fbx",
}

# First animation (playable idle): Looking.fbx from Idle Style folder.
const ANIMATION_PATHS: Array[String] = [
	"res://Assets/Animation/Idle Style/Looking.fbx",
]

# Locomotion (Village Animation folder).
const WALK_ANIMATION: String = "res://Assets/Animation/Village Animation/Walking.fbx"
const RUN_ANIMATIONS: Array[String] = [
	"res://Assets/Animation/Village Animation/Running.fbx",
	"res://Assets/Animation/Village Animation/Sprint.fbx",
]

# Button -> animation clip (combat buttons 1,2,3 and jump).
const BUTTON_ANIMATIONS: Dictionary = {
	&"jump": "res://Assets/Animation/Jump.fbx",
	&"attack": "res://Assets/Animation/Fight Animation/Back Flip To Uppercut.fbx",
	&"ability": "res://Assets/Animation/Fight Animation/Martelo 3.fbx",
	&"fist": "res://Assets/Animation/Fight Animation/Flying Kick.fbx",
}

# Variante "épée équipée" : mêmes boutons, animations épée (dossier Sword Animation).
const SWORD_BUTTON_ANIMATIONS: Dictionary = {
	&"jump": "res://Assets/Animation/Jump.fbx",
	&"attack": "res://Assets/Animation/Sword Animation/Sword And Shield Attack.fbx",
	&"ability": "res://Assets/Animation/Sword Animation/Sword Combo1.fbx",
	&"fist": "res://Assets/Animation/Sword Animation/Slash Combo 2.fbx",
}

static func model_for(category: StringName) -> String:
	return String(MODEL_PATHS.get(category, MODEL_PATHS[CATEGORY_ARCHER]))

static func categories() -> Array[StringName]:
	return [CATEGORY_ARCHER, CATEGORY_GUERIER, CATEGORY_MALE]

static func button_animation(action_name: StringName) -> String:
	return String(BUTTON_ANIMATIONS.get(action_name, ""))

static func has_button(action_name: StringName) -> bool:
	return BUTTON_ANIMATIONS.has(action_name)
