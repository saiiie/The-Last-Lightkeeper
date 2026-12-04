shader_type canvas_item;
render_mode unshaded;

uniform vec2 route_x = vec2(-640.0, 4060.0);
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float billow(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	vec2 fade = local * local * (3.0 - 2.0 * local);
	return mix(
		mix(grain(cell), grain(cell + vec2(1.0, 0.0)), fade.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0, 1.0)), fade.x),
		fade.y
	);
}

void fragment() {
	vec2 pixel = floor(world_position / 4.0) * 4.0;
	float depth = smoothstep(mix(route_x.x, route_x.y, 0.18), route_x.y, pixel.x);
	float body = billow(pixel / vec2(330.0, 116.0) + vec2(-TIME * 0.021, TIME * 0.008));
	float fringe = billow(pixel / vec2(112.0, 53.0) + vec2(-TIME * 0.041, 2.1));
	float wisps = smoothstep(0.34, 0.80, body * 0.72 + fringe * 0.28);
	float opacity = depth * (0.035 + wisps * 0.27);
	COLOR = vec4(mix(vec3(0.58, 0.65, 0.60), vec3(0.54, 0.63, 0.70), depth), opacity);
}
