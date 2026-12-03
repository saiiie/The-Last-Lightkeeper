shader_type canvas_item;

void fragment() {
	vec3 forest = COLOR.rgb;
	float luma = dot(forest, vec3(0.2126, 0.7152, 0.0722));
	vec3 midnight = mix(vec3(0.026, 0.055, 0.098), vec3(0.43, 0.62, 0.82), luma);
	float amber = smoothstep(0.08, 0.25, forest.r - forest.b) * smoothstep(0.24, 0.59, luma);
	COLOR.rgb = mix(forest, midnight, mix(0.34, 0.08, amber));
}
