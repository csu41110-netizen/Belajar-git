extends RefCounted

static func surface_material(base_color: Color, roughness_value: float, metallic_value: float, seed_value: int, uv_scale_value: float = 4.0) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.albedo_texture = _albedo_texture(base_color, seed_value)
	material.roughness = roughness_value
	material.roughness_texture = _roughness_texture(roughness_value, seed_value + 1)
	material.metallic = metallic_value
	material.normal_enabled = true
	material.normal_texture = _normal_texture(seed_value + 2)
	material.normal_scale = 0.7
	material.uv1_scale = Vector3(uv_scale_value, uv_scale_value, 1.0)
	return material

static func flat_material(color_value: Color, roughness_value: float, metallic_value: float) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.albedo_color = color_value
	material.roughness = roughness_value
	material.metallic = metallic_value
	return material

static func emissive_material(color_value: Color, energy_value: float) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.albedo_color = color_value
	material.roughness = 0.4
	material.emission_enabled = true
	material.emission = color_value
	material.emission_energy_multiplier = energy_value
	return material

static func _albedo_texture(base_color: Color, seed_value: int) -> ImageTexture:
	var size = 128
	var noise = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.035
	var image = Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var n = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var factor = clampf(0.78 + n * 0.44, 0.0, 1.25)
			var color = Color(
				clampf(base_color.r * factor, 0.0, 1.0),
				clampf(base_color.g * factor, 0.0, 1.0),
				clampf(base_color.b * factor, 0.0, 1.0)
			)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

static func _roughness_texture(base_roughness: float, seed_value: int) -> ImageTexture:
	var size = 128
	var noise = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.06
	var image = Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var n = noise.get_noise_2d(float(x), float(y))
			var value = clampf(base_roughness + n * 0.28, 0.05, 1.0)
			image.set_pixel(x, y, Color(value, value, value))
	return ImageTexture.create_from_image(image)

static func _normal_texture(seed_value: int) -> ImageTexture:
	var size = 128
	var noise = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.055
	var heights = PackedFloat32Array()
	heights.resize(size * size)
	for y in range(size):
		for x in range(size):
			heights[y * size + x] = noise.get_noise_2d(float(x), float(y))
	var image = Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var left = heights[y * size + (x + size - 1) % size]
			var right = heights[y * size + (x + 1) % size]
			var down = heights[((y + size - 1) % size) * size + x]
			var up = heights[((y + 1) % size) * size + x]
			var normal = Vector3(-(right - left) * 10.0, -(up - down) * 10.0, 1.0).normalized()
			image.set_pixel(x, y, Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, normal.z * 0.5 + 0.5))
	return ImageTexture.create_from_image(image)
