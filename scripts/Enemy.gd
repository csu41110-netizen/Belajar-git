extends CharacterBody3D

signal died(enemy: Node)

const Assets = preload("res://scripts/ProceduralAssets.gd")

var main_ref: Node
var player: Node3D
var health: int = 50
var speed: float = 2.6
var damage: int = 8
var fire_timer: float = 0.0
var dead: bool = false
var rng = RandomNumberGenerator.new()

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	rng.seed = get_instance_id()
	var shape = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)
	_build_visual()
	fire_timer = rng.randf_range(0.5, 1.5)

func _physics_process(delta: float) -> void:
	if dead or player == null or not is_instance_valid(player):
		return
	fire_timer -= delta
	var to_player = player.global_position - global_position
	to_player.y = 0.0
	var distance = to_player.length()
	var direction = to_player.normalized() if distance > 0.001 else Vector3.ZERO
	if distance > 1.4:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		rotation.y = atan2(-direction.x, -direction.z)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	move_and_slide()
	global_position.x = clampf(global_position.x, -86.0, 86.0)
	global_position.z = clampf(global_position.z, -86.0, 86.0)
	if distance < 32.0 and fire_timer <= 0.0:
		fire_timer = rng.randf_range(1.0, 1.8)
		if main_ref != null and main_ref.has_method("play_world_sound"):
			main_ref.play_world_sound("enemy_shot", global_position)
		if rng.randf() < 0.65 and player.has_method("take_damage"):
			player.take_damage(damage)

func take_damage(amount: int, hit_position: Vector3, direction: Vector3) -> void:
	if dead:
		return
	health = maxi(0, health - amount)
	if main_ref != null and main_ref.has_method("play_world_sound"):
		main_ref.play_world_sound("hit", hit_position)
	if health <= 0:
		_die()
		return
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3(1.08, 0.92, 1.08), 0.06)
	tween.tween_property(self, "scale", Vector3.ONE, 0.12)

func _build_visual() -> void:
	var body_mesh = CapsuleMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 1.2
	var body = MeshInstance3D.new()
	body.mesh = body_mesh
	body.position = Vector3(0, 0.9, 0)
	body.material_override = Assets.flat_material(Color(0.16, 0.24, 0.15), 0.85, 0.0)
	add_child(body)
	var head_mesh = SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	var head = MeshInstance3D.new()
	head.mesh = head_mesh
	head.position = Vector3(0, 1.65, 0)
	head.material_override = Assets.flat_material(Color(0.45, 0.34, 0.22), 0.8, 0.0)
	add_child(head)
	var visor_mesh = BoxMesh.new()
	visor_mesh.size = Vector3(0.28, 0.06, 0.05)
	var visor = MeshInstance3D.new()
	visor.mesh = visor_mesh
	visor.position = Vector3(0, 1.68, -0.2)
	visor.material_override = Assets.emissive_material(Color(1.0, 0.12, 0.08), 2.5)
	add_child(visor)
	var weapon_mesh = BoxMesh.new()
	weapon_mesh.size = Vector3(0.12, 0.12, 0.7)
	var weapon = MeshInstance3D.new()
	weapon.mesh = weapon_mesh
	weapon.position = Vector3(0.35, 1.05, -0.25)
	weapon.material_override = Assets.flat_material(Color(0.08, 0.09, 0.08), 0.4, 0.6)
	add_child(weapon)

func _die() -> void:
	dead = true
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	died.emit(self)
	if main_ref != null and main_ref.has_method("play_world_sound"):
		main_ref.play_world_sound("enemy_down", global_position)
	var tween = create_tween()
	tween.tween_property(self, "rotation:z", PI * 0.5, 0.35)
	tween.tween_callback(queue_free)
