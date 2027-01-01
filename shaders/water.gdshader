shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.05, 0.18, 0.22, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.12, 0.38, 0.42, 1.0);
uniform vec4 foam_color : source_color = vec4(0.85, 0.95, 0.92, 1.0);
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

varying vec3 world_position;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float wave = sin(world.x * 1.7 + TIME * 1.8) * 0.045;
	wave += sin(world.z * 0.65 - TIME * 1.3) * 0.035;
	VERTEX.y += wave;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 flow = vec2(world_position.x * 0.35, world_position.z * 0.22 - TIME * 0.8);
	float n = noise2d(flow * 2.0);
	float ripples = noise2d(flow * 5.0 + vec2(TIME * 0.15, 0.0));
	vec2 refract_uv = SCREEN_UV;
	refract_uv.x += (n - 0.5) * 0.018;
	refract_uv.y += (ripples - 0.5) * 0.012;
	vec3 refracted = texture(screen_texture, refract_uv).rgb;
	vec3 reflected = texture(screen_texture, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y)).rgb;
	float bank = 1.0 - smoothstep(4.5, 7.0, abs(world_position.x));
	float foam_noise = noise2d(vec2(world_position.x * 2.0, world_position.z * 0.8 - TIME * 1.4));
	float foam = bank * smoothstep(0.58, 0.82, foam_noise);
	vec3 water_color = mix(deep_color.rgb, shallow_color.rgb, n);
	ALBEDO = mix(water_color, refracted, 0.32) + reflected * 0.08;
	ROUGHNESS = mix(0.12, 0.32, ripples);
	METALLIC = 0.08;
	SPECULAR = 0.65;
	EMISSION = foam_color.rgb * foam * 0.35;
	ALPHA = mix(0.82, 0.96, foam);
}
