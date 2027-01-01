extends Node3D

const Assets = preload("res://scripts/ProceduralAssets.gd")
const PlayerScript = preload("res://scripts/Player.gd")
const EnemyScript = preload("res://scripts/Enemy.gd")
const HUDScript = preload("res://scripts/HUD.gd")
const WATER_SHADER = preload("res://shaders/water.gdshader")
const TREE_COUNT = 140
const GRASS_COUNT = 450
const ROCK_COUNT = 50

var rng = RandomNumberGenerator.new()
var noise = FastNoiseLite.new()
var player
var hud
var enemies_remaining: int = 0
var game_over: bool = false
var pickups: Array = []
var audio_streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = 20270101
	noise.seed = 17
	noise.frequency = 0.025
	_setup_input()
	_create_environment()
	_create_terrain()
	_create_water()
	_create_vegetation()
	_create_hud()
	_create_player()
	_create_enemies()
	_create_pickups()
	_create_audio()
	hud.set_objective("Musuh tersisa: %d" % enemies_remaining)

func _process(_delta: float) -> void:
	if get_tree().paused or game_over or player == null:
		return
	for i in range(pickups.size() - 1, -1, -1):
		var pickup = pickups[i]
		if not is_instance_valid(pickup.node):
			pickups.remove_at(i)
			continue
		if player.global_position.distance_to(pickup.node.global_position) < 2.0:
			if pickup.type == "health":
				player.heal(pickup.amount)
				hud.show_message("Kesehatan +%d" % pickup.amount)
			else:
				player.add_ammo(pickup.amount)
				hud.show_message("Amunisi +%d" % pickup.amount)
			play_world_sound("pickup", pickup.node.global_position)
			pickup.node.queue_free()
			pickups.remove_at(i)

func _unhandled_input(event: InputEvent) -> void:
	if game_over and event.is_action_pressed("restart"):
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if not game_over and event.is_action_pressed("pause"):
		var now_paused = not get_tree().paused
		get_tree().paused = now_paused
		_set_mouse_captured(not now_paused)
		if now_paused:
			hud.show_message("JEDA - Esc untuk lanjut", 9999.0)
		else:
			hud.show_message("", 0.0)

func _setup_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("sprint", KEY_SHIFT)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("reload", KEY_R)
	_add_key_action("shoot", KEY_F)
	_add_key_action("pause", KEY_ESCAPE)
	_add_key_action("restart", KEY_ENTER)
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
	var mouse_event = InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("shoot", mouse_event)

func _add_key_action(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event = InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)

func _create_environment() -> void:
	var world_environment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment = Environment.new()
	var sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.32, 0.48)
	sky_material.sky_horizon_color = Color(1.0, 0.72, 0.45)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.12)
	sky_material.ground_horizon_color = Color(0.65, 0.55, 0.4)
	sky_material.sun_angle_max = 18.0
	var sky = Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.5
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.15
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.75, 0.72, 0.62)
	environment.fog_light_energy = 0.6
	environment.fog_density = 0.008
	environment.fog_height = 1.5
	environment.fog_height_density = 0.35
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.015
	environment.volumetric_fog_albedo = Color(0.8, 0.75, 0.65)
	environment.volumetric_fog_length = 45.0
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.05
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 1.15
	world_environment.environment = environment
	add_child(world_environment)
	var sun = DirectionalLight3D.new()
	sun.name = "GoldenHourSun"
	sun.rotation_degrees = Vector3(-38, -28, 0)
	sun.light_color = Color(1.0, 0.78, 0.5)
	sun.light_energy = 1.25
	sun.light_angular_distance = 2.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

func _create_terrain() -> void:
	var data = _build_terrain_data()
	var terrain = MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = data.mesh
	terrain.material_override = Assets.surface_material(Color(0.24, 0.34, 0.18), 0.92, 0.0, 11, 10.0)
	add_child(terrain)
	var body = StaticBody3D.new()
	body.name = "TerrainCollision"
	var collision = CollisionShape3D.new()
	var shape = ConcavePolygonShape3D.new()
	shape.set_faces(data.faces)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_terrain_data() -> Dictionary:
	var segments = 48
	var world_size = 180.0
	var half = world_size * 0.5
	var step = world_size / float(segments)
	var heights: Array = []
	for iz in range(segments + 1):
		var row: Array = []
		for ix in range(segments + 1):
			var x = -half + ix * step
			var z = -half + iz * step
			row.append(terrain_height(x, z))
		heights.append(row)
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces = PackedVector3Array()
	for iz in range(segments):
		for ix in range(segments):
			var x0 = -half + ix * step
			var x1 = x0 + step
			var z0 = -half + iz * step
			var z1 = z0 + step
			var row0: Array = heights[iz]
			var row1: Array = heights[iz + 1]
			var a = Vector3(x0, row0[ix], z0)
			var b = Vector3(x1, row0[ix + 1], z0)
			var c = Vector3(x0, row1[ix], z1)
			var d = Vector3(x1, row1[ix + 1], z1)
			_add_terrain_triangle(surface, faces, a, c, b)
			_add_terrain_triangle(surface, faces, b, c, d)
	surface.generate_tangents()
	return {"mesh": surface.commit(), "faces": faces}

func _add_terrain_triangle(surface: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal = (b - a).cross(c - a).normalized()
	if normal.y < 0.0:
		normal = -normal
	for vertex in [a, b, c]:
		surface.set_normal(normal)
		surface.set_uv(Vector2(vertex.x, vertex.z) / 8.0)
		surface.add_vertex(vertex)
		faces.append(vertex)

func terrain_height(x: float, z: float) -> float:
	var base = noise.get_noise_2d(x, z) * 3.2 + sin(z * 0.045) * 0.8
	var bank = smoothstep(5.0, 16.0, absf(x))
	var bed = -1.6 + noise.get_noise_2d(x * 0.5, z * 0.5) * 0.15
	return lerpf(bed, base + 0.6, bank)

func _create_water() -> void:
	var water = MeshInstance3D.new()
	water.name = "River"
	var plane = PlaneMesh.new()
	plane.size = Vector2(14, 180)
	plane.subdivide_width = 4
	plane.subdivide_depth = 32
	water.mesh = plane
	var material = ShaderMaterial.new()
	material.shader = WATER_SHADER
	water.material_override = material
	water.position = Vector3(0, 0.05, 0)
	add_child(water)

func _create_vegetation() -> void:
	_scatter_trees()
	_scatter_grass()
	_scatter_rocks()

func _scatter_trees() -> void:
	var trunk_instances = MultiMeshInstance3D.new()
	trunk_instances.name = "TreeTrunks"
	var trunk_multi = MultiMesh.new()
	trunk_multi.transform_format = MultiMesh.TRANSFORM_3D
	var trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 4.0
	trunk_mesh.radial_segments = 8
	trunk_multi.mesh = trunk_mesh
	trunk_multi.instance_count = TREE_COUNT
	trunk_instances.material_override = Assets.surface_material(Color(0.25, 0.16, 0.09), 0.95, 0.0, 21, 2.0)
	add_child(trunk_instances)
	var leaf_instances = MultiMeshInstance3D.new()
	leaf_instances.name = "TreeLeaves"
	var leaf_multi = MultiMesh.new()
	leaf_multi.transform_format = MultiMesh.TRANSFORM_3D
	var leaf_mesh = CylinderMesh.new()
	leaf_mesh.top_radius = 0.0
	leaf_mesh.bottom_radius = 2.0
	leaf_mesh.height = 6.0
	leaf_mesh.radial_segments = 10
	leaf_multi.mesh = leaf_mesh
	leaf_multi.instance_count = TREE_COUNT
	leaf_instances.material_override = Assets.surface_material(Color(0.12, 0.3, 0.14), 0.88, 0.0, 31, 3.0)
	add_child(leaf_instances)
	var tree_body = StaticBody3D.new()
	tree_body.name = "TreeColliders"
	add_child(tree_body)
	for i in range(TREE_COUNT):
		var x = rng.randf_range(-84.0, 84.0)
		var z = rng.randf_range(-84.0, 84.0)
		while absf(x) < 11.0:
			x = rng.randf_range(-84.0, 84.0)
		var y = terrain_height(x, z)
		var scale_value = rng.randf_range(0.75, 1.35)
		var basis = Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(scale_value, scale_value, scale_value))
		trunk_multi.set_instance_transform(i, Transform3D(basis, Vector3(x, y + 2.0 * scale_value, z)))
		leaf_multi.set_instance_transform(i, Transform3D(basis, Vector3(x, y + 5.0 * scale_value, z)))
		var collision = CollisionShape3D.new()
		var shape = CylinderShape3D.new()
		shape.radius = 0.35 * scale_value
		shape.height = 4.0 * scale_value
		collision.shape = shape
		collision.position = Vector3(x, y + 2.0 * scale_value, z)
		tree_body.add_child(collision)

func _scatter_grass() -> void:
	var instances = MultiMeshInstance3D.new()
	instances.name = "GrassScatter"
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.08, 0.7, 0.08)
	multi.mesh = mesh
	multi.instance_count = GRASS_COUNT
	instances.material_override = Assets.flat_material(Color(0.2, 0.42, 0.16), 0.9, 0.0)
	add_child(instances)
	for i in range(GRASS_COUNT):
		var x = rng.randf_range(-84.0, 84.0)
		var z = rng.randf_range(-84.0, 84.0)
		while absf(x) < 8.0:
			x = rng.randf_range(-84.0, 84.0)
		var scale_value = rng.randf_range(0.6, 1.4)
		var y = terrain_height(x, z)
		var basis = Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(scale_value, scale_value, scale_value))
		multi.set_instance_transform(i, Transform3D(basis, Vector3(x, y + 0.35 * scale_value, z)))

func _scatter_rocks() -> void:
	var instances = MultiMeshInstance3D.new()
	instances.name = "RockScatter"
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var mesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	multi.mesh = mesh
	multi.instance_count = ROCK_COUNT
	instances.material_override = Assets.surface_material(Color(0.32, 0.34, 0.31), 0.95, 0.0, 41, 2.0)
	add_child(instances)
	for i in range(ROCK_COUNT):
		var x = rng.randf_range(-84.0, 84.0)
		var z = rng.randf_range(-84.0, 84.0)
		var scale_value = rng.randf_range(0.4, 1.4)
		var y = terrain_height(x, z)
		var basis = Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(scale_value, scale_value * 0.7, scale_value))
		multi.set_instance_transform(i, Transform3D(basis, Vector3(x, y + 0.3 * scale_value, z)))

func _create_hud() -> void:
	hud = HUDScript.new()
	hud.name = "HUD"
	add_child(hud)

func _create_player() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	player.main_ref = self
	player.spawn_position = Vector3(22, terrain_height(22, 35) + 0.2, 35)
	player.position = player.spawn_position
	player.health_changed.connect(hud.set_health)
	player.ammo_changed.connect(hud.set_ammo)
	player.died.connect(_on_player_died)
	add_child(player)

func _create_enemies() -> void:
	var container = Node3D.new()
	container.name = "Enemies"
	add_child(container)
	var positions = [
		Vector2(-25, -30), Vector2(30, -45), Vector2(-40, 10), Vector2(45, 20),
		Vector2(-20, 55), Vector2(20, 65), Vector2(-55, -60), Vector2(55, 55)
	]
	for i in range(positions.size()):
		var enemy = EnemyScript.new()
		enemy.name = "Enemy%d" % i
		enemy.player = player
		enemy.main_ref = self
		var x = positions[i].x
		var z = positions[i].y
		enemy.position = Vector3(x, terrain_height(x, z) + 0.2, z)
		enemy.died.connect(_on_enemy_died)
		container.add_child(enemy)
		enemies_remaining += 1

func _create_pickups() -> void:
	var definitions = [
		{"position": Vector2(18, 30), "type": "health", "amount": 25},
		{"position": Vector2(-18, -20), "type": "ammo", "amount": 24},
		{"position": Vector2(35, 50), "type": "health", "amount": 25},
		{"position": Vector2(-40, 35), "type": "ammo", "amount": 24}
	]
	for definition in definitions:
		var x = definition.position.x
		var z = definition.position.y
		var crate = MeshInstance3D.new()
		crate.name = "Pickup"
		var mesh = BoxMesh.new()
		mesh.size = Vector3(0.6, 0.6, 0.6)
		crate.mesh = mesh
		var color = Color(0.2, 0.9, 0.45) if definition.type == "health" else Color(0.2, 0.55, 1.0)
		crate.material_override = Assets.emissive_material(color, 1.8)
		crate.position = Vector3(x, terrain_height(x, z) + 0.6, z)
		add_child(crate)
		var light = OmniLight3D.new()
		light.light_color = color
		light.light_energy = 0.6
		light.omni_range = 3.0
		crate.add_child(light)
		pickups.append({"node": crate, "type": definition.type, "amount": definition.amount})

func _create_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	audio_streams = {
		"enemy_shot": load("res://assets/audio/enemy_shot.wav"),
		"enemy_down": load("res://assets/audio/enemy_down.wav"),
		"hit": load("res://assets/audio/hit.wav"),
		"pickup": load("res://assets/audio/pickup.wav")
	}
	var ambient = AudioStreamPlayer.new()
	ambient.name = "ForestAmbience"
	ambient.stream = load("res://assets/audio/ambient_forest.wav")
	ambient.volume_db = -20.0
	add_child(ambient)
	if DisplayServer.get_name() != "headless":
		ambient.finished.connect(ambient.play)
		ambient.play()

func play_world_sound(sound_name: String, world_position: Vector3) -> void:
	if not audio_streams.has(sound_name):
		return
	var sound = AudioStreamPlayer3D.new()
	sound.stream = audio_streams[sound_name]
	sound.volume_db = -8.0
	sound.max_distance = 60.0
	add_child(sound)
	sound.global_position = world_position
	sound.finished.connect(sound.queue_free)
	sound.play()

func spawn_impact(world_position: Vector3, normal: Vector3) -> void:
	var particles = CPUParticles3D.new()
	particles.amount = 8
	particles.lifetime = 0.35
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = normal
	particles.spread = 45.0
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 3.0
	particles.gravity = Vector3(0, -5, 0)
	particles.scale_amount_min = 0.03
	particles.scale_amount_max = 0.08
	particles.color = Color(1.0, 0.75, 0.35)
	var quad = QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	quad.material = Assets.emissive_material(Color(1.0, 0.6, 0.2), 2.0)
	particles.mesh = quad
	particles.position = world_position + normal * 0.05
	add_child(particles)
	particles.emitting = true
	get_tree().create_timer(0.8).timeout.connect(particles.queue_free)

func _on_enemy_died(_enemy: Node) -> void:
	enemies_remaining = maxi(0, enemies_remaining - 1)
	hud.set_objective("Musuh tersisa: %d" % enemies_remaining)
	if enemies_remaining == 0 and not game_over:
		game_over = true
		hud.show_message("MISI SELESAI - Tekan Enter untuk ulang", 9999.0)
		_set_mouse_captured(false)
		get_tree().paused = true

func _on_player_died() -> void:
	if game_over:
		return
	game_over = true
	hud.show_message("KALAH - Tekan Enter untuk ulang", 9999.0)
	_set_mouse_captured(false)
	get_tree().paused = true

func _set_mouse_captured(captured: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE)

func _exit_tree() -> void:
	_stop_audio(self)
	audio_streams.clear()

func _stop_audio(node: Node) -> void:
	for child in node.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()
			child.stream = null
		_stop_audio(child)
