extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal ammo_changed(current: int, reserve: int)
signal died
signal fired

const Assets = preload("res://scripts/ProceduralAssets.gd")
const MAX_HEALTH = 100
const MAGAZINE_SIZE = 12
const START_RESERVE = 48
const MAX_RESERVE = 96
const MOVE_SPEED = 6.0
const SPRINT_SPEED = 9.0
const JUMP_SPEED = 5.0
const GRAVITY = 18.0
const FIRE_INTERVAL = 0.16
const RELOAD_TIME = 1.25

var main_ref: Node
var spawn_position: Vector3 = Vector3.ZERO
var controls_enabled: bool = true
var health: int = MAX_HEALTH
var ammo: int = MAGAZINE_SIZE
var reserve: int = START_RESERVE
var yaw: float = 0.0
var pitch: float = 0.0
var fire_timer: float = 0.0
var reload_timer: float = 0.0
var reloading: bool = false
var flash_timer: float = 0.0
var camera: Camera3D
var muzzle_light: OmniLight3D
var muzzle_flash: MeshInstance3D
var sound_player: AudioStreamPlayer
var sounds: Dictionary = {}

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)
	_build_camera()
	_build_weapon()
	_build_audio()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	health_changed.emit(health, MAX_HEALTH)
	ammo_changed.emit(ammo, reserve)

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0022
		pitch = clampf(pitch - event.relative.y * 0.0022, -1.25, 1.25)
		rotation.y = yaw
		camera.rotation.x = pitch

func _process(delta: float) -> void:
	fire_timer = maxf(0.0, fire_timer - delta)
	if reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			_finish_reload()
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0:
			muzzle_flash.visible = false
			muzzle_light.light_energy = 0.0
	if not controls_enabled:
		return
	if Input.is_action_pressed("shoot"):
		shoot()
	if Input.is_action_just_pressed("reload"):
		reload()

func _physics_process(delta: float) -> void:
	if not controls_enabled:
		return
	var input_direction = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = (transform.basis * Vector3(input_direction.x, 0, input_direction.y)).normalized()
	var speed = SPRINT_SPEED if Input.is_action_pressed("sprint") else MOVE_SPEED
	if absf(global_position.x) < 6.0 and global_position.y < 1.0:
		speed *= 0.55
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = -0.5
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_SPEED
	move_and_slide()
	global_position.x = clampf(global_position.x, -86.0, 86.0)
	global_position.z = clampf(global_position.z, -86.0, 86.0)
	if global_position.y < -12.0:
		global_position = spawn_position + Vector3(0, 2, 0)
		velocity = Vector3.ZERO

func shoot() -> void:
	if not controls_enabled or reloading or fire_timer > 0.0:
		return
	if ammo <= 0:
		_play_sound("empty")
		fire_timer = 0.25
		return
	ammo -= 1
	fire_timer = FIRE_INTERVAL
	ammo_changed.emit(ammo, reserve)
	fired.emit()
	_play_sound("shot")
	muzzle_flash.visible = true
	muzzle_light.light_energy = 5.0
	flash_timer = 0.05
	var from = camera.global_transform.origin
	var to = from - camera.global_transform.basis.z * 120.0
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		var collider = result.get("collider")
		if collider is Object and collider.has_method("take_damage"):
			collider.take_damage(25, result.position, -camera.global_transform.basis.z)
		if main_ref != null and main_ref.has_method("spawn_impact"):
			main_ref.spawn_impact(result.position, result.normal)

func reload() -> void:
	if not controls_enabled or reloading or ammo >= MAGAZINE_SIZE or reserve <= 0:
		return
	reloading = true
	reload_timer = RELOAD_TIME
	_play_sound("reload")

func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, MAX_HEALTH)
	if health == 0:
		controls_enabled = false
		died.emit()

func heal(amount: int) -> void:
	health = mini(MAX_HEALTH, health + amount)
	health_changed.emit(health, MAX_HEALTH)

func add_ammo(amount: int) -> void:
	reserve = mini(MAX_RESERVE, reserve + amount)
	ammo_changed.emit(ammo, reserve)

func _finish_reload() -> void:
	var needed = MAGAZINE_SIZE - ammo
	var loaded = mini(needed, reserve)
	ammo += loaded
	reserve -= loaded
	reloading = false
	ammo_changed.emit(ammo, reserve)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.position = Vector3(0, 1.55, 0)
	camera.fov = 75.0
	camera.current = true
	var attributes = CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 28.0
	attributes.dof_blur_far_transition = 12.0
	camera.attributes = attributes
	add_child(camera)

func _build_weapon() -> void:
	var weapon_root = Node3D.new()
	weapon_root.name = "Rifle"
	weapon_root.position = Vector3(0.32, -0.28, -0.55)
	camera.add_child(weapon_root)
	var gun_material = Assets.flat_material(Color(0.12, 0.14, 0.13), 0.35, 0.7)
	_add_box(weapon_root, Vector3(0.12, 0.14, 0.65), Vector3(0, 0, -0.1), gun_material)
	_add_box(weapon_root, Vector3(0.06, 0.06, 0.45), Vector3(0, 0.02, -0.55), gun_material)
	_add_box(weapon_root, Vector3(0.08, 0.2, 0.12), Vector3(0, -0.14, 0.05), gun_material)
	var muzzle = Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0.02, -0.8)
	weapon_root.add_child(muzzle)
	var sphere = SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	sphere.material = Assets.emissive_material(Color(1.0, 0.62, 0.2), 4.0)
	muzzle_flash = MeshInstance3D.new()
	muzzle_flash.mesh = sphere
	muzzle_flash.visible = false
	muzzle.add_child(muzzle_flash)
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.65, 0.25)
	muzzle_light.omni_range = 4.0
	muzzle_light.light_energy = 0.0
	muzzle.add_child(muzzle_light)

func _build_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	sounds = {
		"shot": load("res://assets/audio/rifle_shot.wav"),
		"reload": load("res://assets/audio/reload.wav"),
		"empty": load("res://assets/audio/empty.wav")
	}
	sound_player = AudioStreamPlayer.new()
	sound_player.volume_db = -4.0
	add_child(sound_player)

func _add_box(parent: Node3D, box_size: Vector3, box_position: Vector3, material: Material) -> void:
	var mesh = BoxMesh.new()
	mesh.size = box_size
	var instance = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = box_position
	instance.material_override = material
	parent.add_child(instance)

func _play_sound(sound_name: String) -> void:
	if not sounds.has(sound_name) or sound_player == null:
		return
	sound_player.stream = sounds[sound_name]
	sound_player.play()
