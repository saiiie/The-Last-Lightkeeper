shader_type canvas_item;

uniform sampler2D amber_core : filter_linear, repeat_disable;
uniform float rite_mix : hint_range(0.0, 1.0) = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 current = texture(TEXTURE, UV);
	vec4 amber = texture(amber_core, UV);
	COLOR = mix(current, amber, rite_mix) * tint;
}
