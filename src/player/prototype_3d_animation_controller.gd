class_name Prototype3DAnimationController
extends RefCounted

## Durée de blend (transition) entre deux clips d'animation.
const TRANSITION_BLEND_TIME: float = 0.2
## Temps de marche avant de passer en course (secondes).
const WALK_TO_RUN_DELAY: float = 1.0

var _actor: Prototype3DActor = null
var _player: AnimationPlayer = null
var _embedded_clips: Array[StringName] = []
var _button_clips: Dictionary = {}
var _clip_index: int = 0
var _action_lock_left: float = 0.0

# Locomotion
var _walk_clip: StringName = &""
var _run_clips: Array[StringName] = []
var _walk_time: float = 0.0
var _current_loco: StringName = &"" # "", "idle", "walk", "run"
var _active_run_clip: StringName = &""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(actor: Prototype3DActor, visual: Node3D) -> void:
	_actor = actor
	_rng.randomize()
	_player = visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _player == null:
		return
	_player.root_node = NodePath("..")
	# Transition fluide entre les clips d'animation.
	_player.playback_default_blend_time = TRANSITION_BLEND_TIME
	_ensure_target_bones(visual)
	var animation_library: AnimationLibrary = _get_or_create_library()
	# Locomotion cycle (idle/run) used when no button action is playing.
	for path: String in CharacterAnimationCatalog.ANIMATION_PATHS:
		_add_animation_from_path(animation_library, visual, path, StringName("cycle_%d" % _embedded_clips.size()), true, &"", true)
	# Locomotion walk/run from Village Animation folder.
	_add_locomotion_clip(animation_library, visual, CharacterAnimationCatalog.WALK_ANIMATION, &"loc_walk", true)
	_walk_clip = &"loc_walk" if animation_library.has_animation(&"loc_walk") else &""
	var run_index: int = 0
	for run_path: String in CharacterAnimationCatalog.RUN_ANIMATIONS:
		var run_name: StringName = StringName("loc_run_%d" % run_index)
		_add_locomotion_clip(animation_library, visual, run_path, run_name, true)
		if animation_library.has_animation(run_name):
			_run_clips.append(run_name)
		run_index += 1
	# Button/action animations : Fight Animation par défaut, Sword Animation si épée équipée.
	var button_map: Dictionary = CharacterAnimationCatalog.BUTTON_ANIMATIONS
	if is_instance_valid(_actor) and _actor.has_method("is_sword_equipped") and _actor.is_sword_equipped():
		button_map = CharacterAnimationCatalog.SWORD_BUTTON_ANIMATIONS
	for action_name: StringName in button_map.keys():
		var anim_path: String = String(button_map[action_name])
		_add_animation_from_path(animation_library, visual, anim_path, StringName("btn_%s" % String(action_name)), false, action_name, false)
	if _embedded_clips.is_empty() and _button_clips.is_empty() and _walk_clip == &"":
		return
	if not _player.animation_finished.is_connected(_on_animation_finished):
		_player.animation_finished.connect(_on_animation_finished)
	_play_idle()


func _ensure_target_bones(visual: Node3D) -> void:
	var skeleton: Skeleton3D = visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	var paths: Array[String] = []
	for path: String in CharacterAnimationCatalog.ANIMATION_PATHS:
		paths.append(path)
	paths.append(CharacterAnimationCatalog.WALK_ANIMATION)
	for p: String in CharacterAnimationCatalog.RUN_ANIMATIONS:
		paths.append(p)
	for path: String in CharacterAnimationCatalog.BUTTON_ANIMATIONS.values():
		paths.append(path)
	var bone_names: Dictionary = {}
	for path: String in paths:
		if not ResourceLoader.exists(path):
			continue
		var anim_scene: PackedScene = load(path) as PackedScene
		if anim_scene == null:
			continue
		var root: Node3D = anim_scene.instantiate() as Node3D
		if root == null:
			continue
		var source_player: AnimationPlayer = root.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if source_player != null:
			for source_name: String in source_player.get_animation_list():
				var source_clip: Animation = source_player.get_animation(StringName(source_name))
				for track_index: int in range(source_clip.get_track_count()):
					var source_path: NodePath = source_clip.track_get_path(track_index)
					var subname_index: int = source_path.get_subname_count() - 1
					if subname_index < 0:
						continue
					var bone_name: StringName = source_path.get_subname(subname_index)
					if bone_name.is_empty():
						continue
					var resolved: String = _resolve_bone_name(skeleton, String(bone_name))
					var key: String = resolved if resolved != "" else String(bone_name)
					if not bone_names.has(key):
						bone_names[key] = true
		root.free()
	for bone_name: String in bone_names.keys():
		if skeleton.find_bone(bone_name) < 0:
			skeleton.add_bone(bone_name)


func _get_or_create_library() -> AnimationLibrary:
	if _player.has_animation_library(&""):
		return _player.get_animation_library(&"")
	var animation_library: AnimationLibrary = AnimationLibrary.new()
	_player.add_animation_library(&"", animation_library)
	return animation_library


func _add_animation_from_path(animation_library: AnimationLibrary, visual: Node3D, path: String, target_name: StringName, add_to_cycle: bool, action_name: StringName = &"", loop_clip: bool = false) -> void:
	if not ResourceLoader.exists(path):
		return
	var animation_scene: PackedScene = load(path) as PackedScene
	if animation_scene == null:
		return
	var animation_root: Node3D = animation_scene.instantiate() as Node3D
	if animation_root == null:
		return
	var source_player: AnimationPlayer = animation_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if source_player != null:
		for source_name: String in source_player.get_animation_list():
			var source_clip: Animation = source_player.get_animation(StringName(source_name))
			var retargeted: Animation = _retarget_animation(source_clip, visual)
			if retargeted != null and retargeted.get_track_count() > 0:
				retargeted.loop_mode = Animation.LoopMode.LOOP_LINEAR if loop_clip else Animation.LoopMode.LOOP_NONE
				if not animation_library.has_animation(target_name):
					animation_library.add_animation(target_name, retargeted)
				if add_to_cycle and not _embedded_clips.has(target_name):
					_embedded_clips.append(target_name)
				if action_name != &"":
					_button_clips[action_name] = target_name
				break
	animation_root.free()


func _add_locomotion_clip(animation_library: AnimationLibrary, visual: Node3D, path: String, target_name: StringName, loop_clip: bool) -> void:
	if not ResourceLoader.exists(path):
		return
	var animation_scene: PackedScene = load(path) as PackedScene
	if animation_scene == null:
		return
	var animation_root: Node3D = animation_scene.instantiate() as Node3D
	if animation_root == null:
		return
	var source_player: AnimationPlayer = animation_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if source_player != null:
		for source_name: String in source_player.get_animation_list():
			var source_clip: Animation = source_player.get_animation(StringName(source_name))
			var retargeted: Animation = _retarget_animation(source_clip, visual)
			if retargeted != null and retargeted.get_track_count() > 0:
				retargeted.loop_mode = Animation.LoopMode.LOOP_LINEAR if loop_clip else Animation.LoopMode.LOOP_NONE
				if not animation_library.has_animation(target_name):
					animation_library.add_animation(target_name, retargeted)
				break
	animation_root.free()


func tick(delta: float, moving: bool, _running: bool) -> void:
	if _player == null or not is_instance_valid(_actor) or not _actor.alive:
		return
	if _action_lock_left > 0.0:
		_action_lock_left = maxf(_action_lock_left - delta, 0.0)
		return
	if moving:
		_update_locomotion(delta)
	else:
		_walk_time = 0.0
		_active_run_clip = &""
		if _current_loco != &"idle":
			_play_idle()
		elif not _player.is_playing():
			_play_idle()


func _update_locomotion(delta: float) -> void:
	# Marche pendant 5s puis bascule en course (choix aléatoire entre Running/Running(1)).
	if _walk_clip == &"" and _run_clips.is_empty():
		# Pas d'anim de locomotion : fallback sur le cycle idle.
		_walk_time = 0.0
		if _current_loco != &"idle":
			_play_idle()
		return
	if _current_loco != &"walk" and _current_loco != &"run":
		# Début/reprise du déplacement : marche, ou course si on marchait déjà depuis assez longtemps.
		if _walk_time >= WALK_TO_RUN_DELAY and not _run_clips.is_empty():
			_start_run_random()
		else:
			_start_walk()
		return
	if _current_loco == &"walk":
		_walk_time += delta
		if _walk_time >= WALK_TO_RUN_DELAY and not _run_clips.is_empty():
			_start_run_random()
		else:
			# S'assurer que le clip marche tourne (loop).
			if _walk_clip != &"" and _player.current_animation != _walk_clip:
				_player.play(_walk_clip)
	elif _current_loco == &"run":
		# Rester en course tant qu'on bouge (clip en loop).
		var clip: StringName = _active_run_clip
		if clip == &"" and not _run_clips.is_empty():
			clip = _run_clips[0]
		if clip != &"" and _player.current_animation != clip:
			_player.play(clip)


func _start_walk() -> void:
	_current_loco = &"walk"
	if _walk_clip != &"" and _player.has_animation(_walk_clip):
		if _player.current_animation != _walk_clip:
			_player.play(_walk_clip)
	else:
		# Pas de walk : on utilise directement une course.
		_start_run_random()


func _start_run_random() -> void:
	if _run_clips.is_empty():
		_start_walk()
		return
	var pick: int = _rng.randi_range(0, _run_clips.size() - 1)
	_active_run_clip = _run_clips[pick]
	_current_loco = &"run"
	if _player.current_animation != _active_run_clip:
		_player.play(_active_run_clip)


func has_clip(clip: StringName) -> bool:
	return _embedded_clips.has(clip) or _button_clips.has(clip) or (_player != null and _player.has_animation(clip))


func play_action(action_name: StringName, duration: float = 0.8) -> void:
	if _player == null:
		return
	var clip_name: StringName = _button_clips.get(action_name, &"")
	if clip_name == &"":
		# Compatibility for old callers.
		if action_name == &"push":
			clip_name = _button_clips.get(&"action", &"")
		elif action_name == &"attack":
			clip_name = _button_clips.get(&"attack", &"")
	if clip_name == &"" or not _player.has_animation(clip_name):
		return
	_action_lock_left = maxf(duration, 0.1)
	# Une action interrompt la locomotion ; au retour on reprend selon l'état actuel.
	# (on garde _walk_time pour ne pas repartir à zéro après chaque action en mouvement)
	_current_loco = &""
	_player.play(clip_name)


func play_melee_attack() -> void:
	play_action(&"attack", 0.9)


func available_melee_clips() -> Array[StringName]:
	return _embedded_clips.duplicate()


func play_ranged_attack() -> void:
	play_action(&"ability", 0.9)


func play_death() -> void:
	play_action(&"super", 1.0)


func is_action_locked() -> bool:
	return _action_lock_left > 0.0


func _normalize_bone_name(bone_name: String) -> String:
	# Mixamo varie: "mixamorig_Hips" vs "mixamorigHips" vs "mixamorig:LeftHand".
	var n: String = bone_name.replace(":", "_").replace(" ", "")
	n = n.to_lower()
	n = n.replace("_", "")
	return n


func _resolve_bone_name(skeleton: Skeleton3D, source_bone: String) -> String:
	var direct: int = skeleton.find_bone(source_bone)
	if direct >= 0:
		return skeleton.get_bone_name(direct)
	var wanted: String = _normalize_bone_name(source_bone)
	for i in range(skeleton.get_bone_count()):
		var candidate: String = skeleton.get_bone_name(i)
		if _normalize_bone_name(candidate) == wanted:
			return candidate
	# Fallback: match by suffix (e.g. "LeftHand")
	var wanted_suffix: String = wanted
	if wanted_suffix.begins_with("mixamorig"):
		wanted_suffix = wanted_suffix.substr("mixamorig".length())
	for i in range(skeleton.get_bone_count()):
		var candidate: String = skeleton.get_bone_name(i)
		var norm: String = _normalize_bone_name(candidate)
		if norm.begins_with("mixamorig"):
			norm = norm.substr("mixamorig".length())
		if norm == wanted_suffix and wanted_suffix != "":
			return candidate
	return ""


func _retarget_animation(source: Animation, visual: Node3D) -> Animation:
	if source == null or visual == null:
		return null
	var skeleton: Skeleton3D = visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return null
	var result: Animation = Animation.new()
	result.length = source.length
	var skeleton_node_path: NodePath = visual.get_path_to(skeleton)
	for track_index: int in source.get_track_count():
		var source_path: NodePath = source.track_get_path(track_index)
		var subname_index: int = source_path.get_subname_count() - 1
		if subname_index < 0:
			continue
		var source_bone: String = String(source_path.get_subname(subname_index))
		var bone_name: String = _resolve_bone_name(skeleton, source_bone)
		if bone_name == "":
			continue
		var track_type: int = source.track_get_type(track_index)
		if track_type not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			continue
		var target_track: int = result.add_track(track_type)
		result.track_set_path(target_track, NodePath(String(skeleton_node_path) + ":" + bone_name))
		result.track_set_interpolation_type(target_track, source.track_get_interpolation_type(track_index))
		# Root-motion in-place: les clips Mixamo déplacent le bone Hips en XZ (avance puis
		# revient au début au loop) -> le perso "glisse" sans avancer. Le déplacement réel est
		# piloté par le CharacterBody3D (code). On garde Y (bob/hauteur) et on fige XZ sur la
		# valeur de la première frame pour que l'animation reste sur place (technique standard).
		var is_hips_pos: bool = track_type == Animation.TYPE_POSITION_3D and bone_name.to_lower().ends_with("hips")
		var base_x: float = 0.0
		var base_z: float = 0.0
		if is_hips_pos and source.track_get_key_count(track_index) > 0:
			var first_val: Variant = source.track_get_key_value(track_index, 0)
			if first_val is Vector3:
				base_x = (first_val as Vector3).x
				base_z = (first_val as Vector3).z
		for key_index: int in source.track_get_key_count(track_index):
			var value: Variant = source.track_get_key_value(track_index, key_index)
			if is_hips_pos and value is Vector3:
				var v: Vector3 = value as Vector3
				value = Vector3(base_x, v.y, base_z)
			result.track_insert_key(target_track, source.track_get_key_time(track_index, key_index), value)
	return result


func _play_idle() -> void:
	if _player == null or _embedded_clips.is_empty():
		return
	_current_loco = &"idle"
	var clip_name: StringName = _embedded_clips[_clip_index % _embedded_clips.size()]
	_clip_index = (_clip_index + 1) % _embedded_clips.size()
	_player.play(clip_name)


func _play_next_animation() -> void:
	# Compat: used nowhere now, keep for safety.
	_play_idle()


func _on_animation_finished(_animation_name: StringName) -> void:
	# Après une action (non-locomotion) ou fin d'un idle, reprendre la bonne boucle.
	if _action_lock_left > 0.0:
		return
	if is_instance_valid(_actor) and _actor.alive:
		# Si on se déplace, la prochaine tick reprendra la locomotion ; sinon idle.
		if _current_loco == &"walk" and _walk_clip != &"":
			_player.play(_walk_clip)
			return
		if _current_loco == &"run" and _active_run_clip != &"":
			_player.play(_active_run_clip)
			return
	_play_idle()
