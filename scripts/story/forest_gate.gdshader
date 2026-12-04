shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float center = 1.0 - abs(UV.x * 2.0 - 1.0);
	float drift = 0.82 + 0.18 * sin(floor(UV.y * 260.0) * 0.12 - TIME * 1.3);
	float ends = smoothstep(0.0, 0.10, UV.y) * smoothstep(0.0, 0.10, 1.0 - UV.y);
	float opacity = pow(center, 2.4) * ends * drift * 0.49;
	COLOR = vec4(0.48, 0.62, 0.57, opacity);
}
