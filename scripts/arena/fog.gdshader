shader_type canvas_item;
render_mode unshaded;

uniform sampler2D border_clouds : filter_linear, repeat_enable;
uniform sampler2D wave_clouds : filter_linear, repeat_enable;
uniform vec2 arena_half_size = vec2(900.0, 550.0);
uniform vec2 player_position;
uniform vec2 beacon_position;
uniform float mist_amount : hint_range(0.0, 1.0) = 0.0;
uniform float drift_time = 0.0;

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 from_edge = abs(world_position) - arena_half_size;
	float edge_distance = max(from_edge.x, from_edge.y);
	float border_shape = smoothstep(-20.0, 180.0, edge_distance);
	float broad_clouds = texture(border_clouds, world_position / 780.0 + drift_time * vec2(0.013, 0.005)).a;
	float thin_clouds = texture(border_clouds, world_position / 460.0 + drift_time * vec2(-0.009, 0.012)).a;
	float border_alpha = border_shape * (0.67 + 0.31 * mix(broad_clouds, thin_clouds, 0.38));

	float player_sight = 1.0 - smoothstep(250.0, 490.0, distance(world_position, player_position));
	float beacon_sight = 1.0 - smoothstep(65.0, 145.0, distance(world_position, beacon_position));
	float haze = texture(wave_clouds, world_position / 450.0 + drift_time * vec2(0.030, -0.014)).a;
	float wisps = texture(wave_clouds, world_position / 295.0 + drift_time * vec2(-0.021, 0.008)).a;
	float mist_alpha = mist_amount * (1.0 - max(player_sight, beacon_sight))
		* (0.76 + 0.22 * mix(haze, wisps, 0.42));

	vec3 border_color = mix(vec3(0.62, 0.64, 0.65), vec3(0.94, 0.95, 0.96), broad_clouds);
	vec3 mist_color = mix(vec3(0.60, 0.68, 0.72), vec3(0.79, 0.85, 0.88), haze);
	float alpha = border_alpha + mist_alpha * (1.0 - border_alpha);
	vec3 color = border_color * border_alpha + mist_color * mist_alpha * (1.0 - border_alpha);
	COLOR = vec4(color / max(alpha, 0.001), alpha);
}
