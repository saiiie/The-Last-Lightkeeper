shader_type canvas_item;
render_mode unshaded;

uniform vec2 route_x = vec2(-640.0, 4060.0);
varying float world_x;

void vertex() {
	world_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	float depth = smoothstep(route_x.x, route_x.y, world_x);
	COLOR.rgb *= mix(vec3(1.05, 1.02, 0.91), vec3(0.53, 0.67, 0.75), depth);
}
