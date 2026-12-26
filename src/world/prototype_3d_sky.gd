class_name Prototype3DSky
extends RefCounted

## Active réellement la scène Sky3D et fournit une solution de repli de ciel si le plugin tarde.


static func configure(root: Node3D) -> void:
	var sky3d: Sky3D = root.get_node_or_null("WorldEnvironment") as Sky3D
	if sky3d == null:
		return
	sky3d.sky_enabled = true
	sky3d.lights_enabled = true
	sky3d.fog_enabled = true
	sky3d.clouds_enabled = true
	sky3d.minutes_per_day = 12.0
	sky3d.update_interval = 0.1
	sky3d.game_time_enabled = true
	sky3d.current_time = 10.0
	sky3d.sky3d_enabled = true
	sky3d.show_sky()
	var scene_environment: Environment = sky3d.environment as Environment
	if scene_environment != null:
		scene_environment.background_mode = Environment.BG_SKY
		scene_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		scene_environment.ambient_light_color = Color(0.43, 0.57, 0.72, 1.0)
		scene_environment.ambient_light_energy = 0.8
		scene_environment.fog_enabled = true
		scene_environment.fog_light_color = Color(0.48, 0.64, 0.78, 1.0)
		scene_environment.fog_light_energy = 0.85
		scene_environment.fog_density = 0.0035
		scene_environment.fog_aerial_perspective = 0.4
