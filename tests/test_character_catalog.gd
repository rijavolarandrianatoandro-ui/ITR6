extends Node

const CATALOG: Script = preload("res://src/player/character_animation_catalog.gd")

func test_new_character_models_exist() -> void:
	assert(ResourceLoader.exists("res://Assets/Villageois.fbx"))
	for action_name: StringName in CATALOG.BUTTON_ANIMATIONS.keys():
		assert(ResourceLoader.exists(String(CATALOG.BUTTON_ANIMATIONS[action_name])))
	for path: String in CATALOG.ANIMATION_PATHS:
		assert(ResourceLoader.exists(path))

func test_character_catalog_maps_models_and_buttons() -> void:
	assert(CATALOG.model_for(CATALOG.CATEGORY_MALE) == "res://Assets/Villageois.fbx")
	assert(CATALOG.has_button(&"jump"))
	assert(CATALOG.has_button(&"attack"))
	assert(CATALOG.has_button(&"ability"))
	assert(CATALOG.has_button(&"fist"))
	assert(not CATALOG.has_button(&"action"))
	assert(not CATALOG.has_button(&"super"))

func test_animation_controller_maps_button_clips() -> void:
	var visual: Node3D = (load("res://Assets/Villageois.fbx") as PackedScene).instantiate() as Node3D
	var actor: Prototype3DActor = Prototype3DActor.new()
	actor.add_child(visual)
	var controller: Prototype3DAnimationController = Prototype3DAnimationController.new()
	controller.setup(actor, visual)
	assert(controller.has_clip(&"jump"))
	assert(controller.has_clip(&"attack"))
	assert(controller.has_clip(&"ability"))
	assert(controller.has_clip(&"fist"))
	var player: AnimationPlayer = visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	assert(player != null)
	var library: AnimationLibrary = null
	if player.has_animation_library(&""):
		library = player.get_animation_library(&"")
	assert(library != null)
	assert(library.has_animation(&"btn_jump"))
	assert(library.has_animation(&"btn_attack"))
	assert(library.has_animation(&"btn_ability"))
	assert(library.has_animation(&"btn_fist"))
	# Locomotion clips (Village Animation) doivent exister et être en boucle.
	assert(library.has_animation(&"loc_walk"), "clip loc_walk manquant")
	assert(library.has_animation(&"loc_run_0"), "clip loc_run_0 manquant")
	assert(library.has_animation(&"loc_run_1"), "clip loc_run_1 manquant")
	for loco in [&"loc_walk", &"loc_run_0", &"loc_run_1"]:
		var loco_clip: Animation = library.get_animation(loco)
		assert(loco_clip != null)
		assert(loco_clip.loop_mode == Animation.LoopMode.LOOP_LINEAR, "locomotion doit boucler")
	for clip_name in [&"btn_jump", &"btn_attack", &"btn_ability", &"btn_fist"]:
		var clip: Animation = library.get_animation(clip_name)
		assert(clip != null)
		assert(clip.get_track_count() > 0, "clip " + String(clip_name) + " n'a pas de tracks")
	visual.free()
	actor.free()


func test_sword_equipped_uses_sword_animations_and_has_stick() -> void:
	# Le mapping sword doit exister pour les 4 boutons.
	for action_name: StringName in [&"jump", &"attack", &"ability", &"fist"]:
		assert(CATALOG.SWORD_BUTTON_ANIMATIONS.has(action_name))
		assert(ResourceLoader.exists(String(CATALOG.SWORD_BUTTON_ANIMATIONS[action_name])))
	# Vérifie que l'acteur équipé épée charge bien les clips et reçoit le bâton en main gauche.
	var visual: Node3D = (load("res://Assets/Villageois.fbx") as PackedScene).instantiate() as Node3D
	var actor: Prototype3DActor = Prototype3DActor.new()
	actor.sword_equipped = true
	actor.add_child(visual)
	# Simule l'état post-configure : _visual connu + setup anim + attache épée.
	actor._visual = visual
	var controller: Prototype3DAnimationController = Prototype3DAnimationController.new()
	controller.setup(actor, visual)
	actor._apply_sword_visual()
	var player: AnimationPlayer = visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	assert(player != null)
	var library: AnimationLibrary = player.get_animation_library(&"")
	assert(library != null)
	for clip_name in [&"btn_jump", &"btn_attack", &"btn_ability", &"btn_fist"]:
		assert(library.has_animation(clip_name))
	# Le bâton doit être attaché à la main gauche.
	var stick: Node = visual.find_child("SwordStick", true, false)
	assert(stick != null)
	var attachment: Node = stick.get_parent()
	assert(attachment is BoneAttachment3D)
	assert(String((attachment as BoneAttachment3D).bone_name).to_lower().contains("lefthand"))
