class_name Prototype3DBuilder
extends RefCounted

## Terrain naturel de la carte : sol physique texturé, sentiers et arbres/rochers instanciés depuis les GLB du pack.

enum Tile { GRASS, GRASS_DARK, DIRT }

const GRID_SIZE: int = 40
const CENTRE: int = int(GRID_SIZE * 0.5)
const TILE_SIZE: float = 8.0
const WORLD_HALF_EXTENT: float = 2048.0

var wilderness: Prototype3DVillage = Prototype3DVillage.new()
var map_data: RTSMapGenerator = null
var terrain_data: GlbTerrainData = GlbTerrainData.new()

var _root: Node3D = null
var _blocked: Dictionary = {}


func build(root: Node3D, player: CharacterBody3D) -> Node3D:
	_root = root
	map_data = root.map_generator as RTSMapGenerator
	terrain_data.load_map()
	_build_ground()
	wilderness.build(root, self)
	var player_visual: Node3D = build_actor_visual(player, GameState.clan, false)
	_spawn_character_showcase(player)
	_spawn_male_village_actor()
	return player_visual


func _spawn_character_showcase(player: CharacterBody3D) -> void:
	var showcase: Node3D = Node3D.new()
	showcase.name = "CharacterShowcase"
	_root.add_child(showcase)
	showcase.global_position = player.global_position
	var models: Array[Dictionary] = [
		{"name": "ToamasinaArcherShowcase", "path": "res://Assets/toamasina_archer.glb", "offset": Vector3(-0.45, 0.0, -0.85)},
		{"name": "ToamasinaGuerierShowcase", "path": "res://Assets/toamasina_guerier.glb", "offset": Vector3(0.45, 0.0, -0.85)},
	]
	for data: Dictionary in models:
		var path: String = String(data["path"])
		if not ResourceLoader.exists(path):
			continue
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			continue
		var model: Node3D = packed.instantiate() as Node3D
		if model == null:
			continue
		model.name = String(data["name"])
		model.position = data["offset"]
		model.scale = Vector3.ONE * 1.05
		showcase.add_child(model)
		var showcase_actor: Prototype3DActor = Prototype3DActor.new()
		showcase_actor.character_category = CharacterAnimationCatalog.CATEGORY_ARCHER if path.ends_with("archer.glb") else CharacterAnimationCatalog.CATEGORY_GUERIER
		var animation_controller: Prototype3DAnimationController = Prototype3DAnimationController.new()
		animation_controller.setup(showcase_actor, model)
		model.set_meta("animation_controller", animation_controller)

## Les modèles FBX (ex. Villageois.fbx) embarquent parfois un Camera3D et un
## OmniLight3D (énergie énorme) ainsi qu'un emission blanc sur les matériaux ;
## la scène gère sa propre caméra et ses lumières.
## texture_path: chemin optionnel d'une texture à appliquer UNIQUEMENT si le modèle
## n'a pas de texture embarquée (cas Villageois). On ne force jamais une texture
## "générique" sur d'autres personnages.
func _clean_fbx_model(model: Node, texture_path: String = "") -> void:
	for child in model.get_children():
		if child is Camera3D or child is OmniLight3D:
			child.free()
	var materials: Array[Material] = []
	var queue: Array = [model]
	while queue.size() > 0:
		var n: Node = queue.pop_back()
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n
			if mi.mesh != null:
				var m: Material = mi.mesh.surface_get_material(0)
				if m is StandardMaterial3D and not materials.has(m):
					materials.append(m)
		for c in n.get_children():
			queue.push_back(c)
	for m in materials:
		var s: StandardMaterial3D = m as StandardMaterial3D
		# Correction ciblée : le Villageois FBX exporte une emission blanche + pas de texture.
		# On ne touche aux matériaux QUE dans ce cas (ou quand une texture_path est fournie
		# explicitement pour ce modèle). Aucun filtre/couleur forcé sur les autres personnages,
		# pour ne pas casser leurs propres skins/textures.
		var is_blank_import: bool = s.albedo_texture == null and s.emission_enabled and s.emission.r > 0.9 and s.emission.g > 0.9 and s.emission.b > 0.9
		if texture_path != "" or is_blank_import:
			s.emission_enabled = false
			s.emission = Color(0, 0, 0, 1)
			if s.albedo_texture == null and texture_path != "" and ResourceLoader.exists(texture_path):
				var tex: Texture2D = load(texture_path) as Texture2D
				if tex != null:
					s.albedo_texture = tex
					s.albedo_color = Color(1.0, 1.0, 1.0, 1.0)


func _spawn_male_village_actor() -> void:
	var path: String = CharacterAnimationCatalog.model_for(CharacterAnimationCatalog.CATEGORY_MALE)
	if not ResourceLoader.exists(path):
		return
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return
	var model: Node3D = packed.instantiate() as Node3D
	if model == null:
		return
	_clean_fbx_model(model, "res://Assets/male_Meshy_AI_Low_Poly_T_Pose_Character_20261224_texture.png")
	model.name = "MaleVillageActor"
	# Place on a solid (non-flat) imported-map surface.
	var spawn: Vector3 = _find_solid_spawn(Vector3(-50.0, 0.0, -50.0))
	model.scale = Vector3.ONE * 1.0
	_root.add_child(model)
	model.global_position = spawn
	var actor: Prototype3DActor = Prototype3DActor.new()
	actor.character_category = CharacterAnimationCatalog.CATEGORY_MALE
	var animation_controller: Prototype3DAnimationController = Prototype3DAnimationController.new()
	animation_controller.setup(actor, model)
	model.set_meta("animation_controller", animation_controller)

func find_solid_spawn(preferred: Vector3) -> Vector3:
	var base_y: float = 5.0
	if terrain_data != null and terrain_data.valid:
		base_y = terrain_data._transform.origin.y + 5.0
	# Scan imported map bounds for a hill (highest non-flat point).
	if terrain_data != null and terrain_data.valid:
		var best: Vector3 = preferred
		var best_h: float = sample_height(preferred)
		var x: float = terrain_data._world_min_x + 8.0
		while x <= terrain_data._world_max_x - 8.0:
			var z: float = terrain_data._world_min_z + 8.0
			while z <= terrain_data._world_max_z - 8.0:
				var h: float = terrain_data.sample_height(x, z)
				if h > best_h:
					best_h = h
					best = Vector3(x, h, z)
				z += 16.0
			x += 16.0
		if best_h > base_y + 0.5:
			return Vector3(best.x, best_h, best.z)
	# Fallback to explicit candidates.
	var candidates: Array[Vector3] = [
		preferred,
		Vector3(-20.0, 0.0, 20.0),
		Vector3(-60.0, 0.0, -20.0),
		Vector3(40.0, 0.0, -60.0),
		Vector3(-40.0, 0.0, -10.0),
		Vector3(-30.0, 0.0, -40.0),
	]
	for candidate: Vector3 in candidates:
		var h: float = sample_height(candidate)
		if absf(h - base_y) > 0.5:
			return Vector3(candidate.x, h, candidate.z)
	var fallback: Vector3 = preferred
	fallback.y = sample_height(fallback)
	return fallback

func _find_solid_spawn(preferred: Vector3) -> Vector3:
	return find_solid_spawn(preferred)


func build_actor_visual(actor: Node3D, clan_id: int, bot: bool) -> Node3D:
	var category: StringName = CharacterAnimationCatalog.CATEGORY_ARCHER
	if clan_id == ClanData.Clan.WARRIOR or (bot and clan_id % 2 == 0):
		category = CharacterAnimationCatalog.CATEGORY_GUERIER
	if actor is Prototype3DActor:
		(actor as Prototype3DActor).character_category = category
	var avatar_path: String = "res://Assets/toamasina_archer.glb"
	if category == CharacterAnimationCatalog.CATEGORY_GUERIER:
		avatar_path = "res://Assets/toamasina_guerier.glb"
	# Fallback to Villageois.fbx when the Toamasina models are not available.
	if not ResourceLoader.exists(avatar_path):
		avatar_path = CharacterAnimationCatalog.model_for(CharacterAnimationCatalog.CATEGORY_MALE)
		if actor is Prototype3DActor:
			(actor as Prototype3DActor).character_category = CharacterAnimationCatalog.CATEGORY_MALE
	if ResourceLoader.exists(avatar_path):
		var avatar_scene: PackedScene = load(avatar_path) as PackedScene
		if avatar_scene != null:
			var avatar: Node3D = avatar_scene.instantiate() as Node3D
			if avatar != null:
				var tex: String = ""
				if avatar_path == CharacterAnimationCatalog.model_for(CharacterAnimationCatalog.CATEGORY_MALE):
					tex = "res://Assets/male_Meshy_AI_Low_Poly_T_Pose_Character_20261224_texture.png"
				_clean_fbx_model(avatar, tex)
				avatar.name = "BodyVisual"
				avatar.scale = Vector3.ONE * 1.05
				actor.add_child(avatar)
				return avatar
	var visual: Node3D = Node3D.new()
	visual.name = "BodyVisual"
	actor.add_child(visual)
	return visual


func _visual_aabb(node: Node3D) -> AABB:
	# AABB dans l'espace local du noeud racine du visuel (sans sa transform propre).
	var found: bool = false
	var result: AABB = AABB()
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		var aabb: AABB = mi.get_aabb()
		var xf: Transform3D = mi.transform
		for i: int in 8:
			var corner: Vector3 = aabb.position + Vector3(
				float(i & 1) * aabb.size.x,
				float((i >> 1) & 1) * aabb.size.y,
				float((i >> 2) & 1) * aabb.size.z)
			var local_corner: Vector3 = xf * corner
			if not found:
				result = AABB(local_corner, Vector3.ZERO)
				found = true
			else:
				result = result.expand(local_corner)
	for child: Node in node.get_children():
		if child is Node3D:
			var child_node: Node3D = child as Node3D
			var child_aabb: AABB = _visual_aabb(child_node)
			if child_aabb.size.length() > 0.0001:
				var cxf: Transform3D = child_node.transform
				for i: int in 8:
					var corner: Vector3 = child_aabb.position + Vector3(
						float(i & 1) * child_aabb.size.x,
						float((i >> 1) & 1) * child_aabb.size.y,
						float((i >> 2) & 1) * child_aabb.size.z)
					var local_corner: Vector3 = cxf * corner
					if not found:
						result = AABB(local_corner, Vector3.ZERO)
						found = true
					else:
						result = result.expand(local_corner)
	return result


func _relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var t: Transform3D = node.transform
	var p: Node = node.get_parent()
	while p != null and p is Node3D and p != root:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


# --- repères de la carte -----------------------------------------------------

## Demi-taille de la carte en mètres (40.0 pour une grille de 40 tuiles de 2 m).
func half_extent() -> float:
	return GRID_SIZE * TILE_SIZE * 0.5


func world_half_extent() -> float:
	if map_data != null:
		return map_data.world_half_extent()
	return WORLD_HALF_EXTENT


func sample_height(world_point: Vector3) -> float:
	if terrain_data != null and terrain_data.valid and terrain_data.contains_world_point(world_point.x, world_point.z):
		return terrain_data.sample_height(world_point.x, world_point.z)
	if map_data == null:
		return 0.0
	return map_data.sample_world_height(world_point.x, world_point.z)


## Centre de la tuile (x, z) en coordonnées monde.
func tile_center(x: int, z: int) -> Vector3:
	var point: Vector3 = Vector3((float(x - CENTRE) + 0.5) * TILE_SIZE, 0.0,
		(float(z - CENTRE) + 0.5) * TILE_SIZE)
	point.y = sample_height(point)
	return point


func tile_of(point: Vector3) -> Vector2i:
	return Vector2i(int(floor(point.x / TILE_SIZE + float(CENTRE))),
		int(floor(point.z / TILE_SIZE + float(CENTRE))))


func in_bounds(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < GRID_SIZE and tile.y < GRID_SIZE


func tile_kind(x: int, z: int) -> int:
	var noise: int = (x * 73856093) ^ (z * 19349663)
	return Tile.GRASS_DARK if noise % 3 == 0 else Tile.GRASS


## Réserve des tuiles (rayon inclus) pour que rien n'y pousse.
func block(tile: Vector2i, radius: int = 0) -> void:
	for dx: int in range(-radius, radius + 1):
		for dz: int in range(-radius, radius + 1):
			_blocked[Vector2i(tile.x + dx, tile.y + dz)] = true


## Réserve une ligne de tuiles (clôtures, rangées bâties).
func block_line(from: Vector2i, to: Vector2i) -> void:
	var steps: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
	var step_x: int = signi(to.x - from.x)
	var step_y: int = signi(to.y - from.y)
	for index: int in steps + 1:
		block(Vector2i(from.x + step_x * index, from.y + step_y * index))


## Emplacement libre : de l'herbe, hors tuiles bâties, et dans la carte.
func is_free(point: Vector3) -> bool:
	var tile: Vector2i = tile_of(point)
	# Sur les grandes cartes (Madagascar), les points hors grille historique sont
	# libres tant qu'ils sont sur terre.
	if not in_bounds(tile):
		if map_data != null:
			return map_data.is_land_at(point.x, point.z)
		return false
	if _blocked.has(tile):
		return false
	# Réserve les eaux selon l'archétype actif.
	if map_data != null:
		if not map_data.is_land_at(point.x, point.z):
			return false
	var kind: int = tile_kind(tile.x, tile.y)
	return kind == Tile.GRASS or kind == Tile.GRASS_DARK


# --- terrain -----------------------------------------------------------------

func _build_ground() -> void:
	_blocked.clear()
	# Les chunks terrain portent leur collision locale; ces murs empêchent une
	# sortie au-delà de la limite du monde streamé.
	var edge: float = world_half_extent()
	var wall_span: float = edge * 2.0 + 8.0
	var wall_height: float = 160.0
	Prototype3DShapes.blocker(_root, Vector3(0.0, -wall_height * 0.5, -edge),
		Vector3(wall_span, 0.0, 8.0), wall_height)
	Prototype3DShapes.blocker(_root, Vector3(0.0, -wall_height * 0.5, edge),
		Vector3(wall_span, 0.0, 8.0), wall_height)
	Prototype3DShapes.blocker(_root, Vector3(-edge, -wall_height * 0.5, 0.0),
		Vector3(8.0, 0.0, wall_span), wall_height)
	Prototype3DShapes.blocker(_root, Vector3(edge, -wall_height * 0.5, 0.0),
		Vector3(8.0, 0.0, wall_span), wall_height)
	block(tile_of(Vector3.ZERO), 2)
	block(Vector2i(30, 12), 12)

