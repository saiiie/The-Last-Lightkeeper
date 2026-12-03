shader_type canvas_item;

void fragment() {
	float grain = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 bronze_shadow = vec3(89.0, 69.0, 44.0) / 255.0;
	vec3 bronze_highlight = vec3(181.0, 150.0, 101.0) / 255.0;
	COLOR.rgb = mix(bronze_shadow, bronze_highlight, smoothstep(0.20, 0.76, grain));
}
