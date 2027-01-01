extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed = load("res://main.tscn") as PackedScene
	if not _require(packed != null, "Main scene gagal dimuat"):
		return
	var scene = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	var player = scene.get_node_or_null("Player")
	if not _require(player != null, "Player tidak ditemukan"):
		return
	var enemy_container = scene.get_node_or_null("Enemies")
	if not _require(enemy_container != null, "Container musuh tidak ditemukan"):
		return
	var enemies = enemy_container.get_children()
	if not _require(enemies.size() == 8, "Jumlah musuh harus 8"):
		return
	for enemy in enemies:
		enemy.set_physics_process(false)
	if not _require(scene.terrain_height(0, 0) < 0.0, "Dasar sungai harus lebih rendah dari permukaan air"):
		return
	var starting_ammo = player.ammo
	player.shoot()
	if not _require(player.ammo == starting_ammo - 1, "Tembakan harus mengurangi amunisi"):
		return
	player.reload()
	player._finish_reload()
	if not _require(player.ammo == 12 and player.reserve == 47, "Reload harus memindahkan amunisi dari reserve"):
		return
	var starting_health = player.health
	player.take_damage(10)
	if not _require(player.health == starting_health - 10, "Damage harus mengurangi kesehatan"):
		return
	var first_enemy = enemies[0]
	first_enemy.take_damage(1000, first_enemy.global_position, Vector3.FORWARD)
	if not _require(scene.enemies_remaining == 7, "Musuh yang mati harus mengurangi objektif"):
		return
	print("SMOKE_TEST_OK")
	scene.queue_free()
	await process_frame
	quit(0)

func _require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition
