shader_type canvas_item;
render_mode unshaded;

uniform float light_strength : hint_range(0.0, 1.0) = 1.0;
varying vec4 backdrop_tint;

void vertex() {
	backdrop_tint = COLOR;
}

float region(vec2 pixel, vec2 center, vec2 radius) {
	vec2 offset = (pixel - center) / radius;
	return 1.0 - smoothstep(0.08, 1.0, dot(offset, offset));
}

float flicker(float time, float phase) {
	return sin(time * 5.4 + phase) * 0.64 + sin(time * 8.1 + phase * 2.0) * 0.36;
}

vec2 flame_motion(vec2 pixel, vec2 wick, float time, float phase) {
	// Keep the candle body and the root of the flame fixed at the wick.
	float height = max(0.0, wick.y - pixel.y);
	float weight = smoothstep(0.0, 6.0, height);
	weight *= region(pixel, wick - vec2(0.0, 5.0), vec2(7.0, 11.0));
	float bend = flicker(time, phase);
	return vec2(2.1 * bend, 2.3 * sin(time * 6.6 + phase)) * weight;
}

float candle_light(vec2 pixel, vec2 wick, float time, float phase) {
	return region(pixel, wick - vec2(0.0, 5.0), vec2(20.0, 22.0))
		* flicker(time, phase);
}

float orbit_mote(vec2 pixel, vec2 center, float angle) {
	vec2 at = center + vec2(22.0 * cos(angle), 13.0 * sin(angle) - 5.0 * cos(angle));
	vec2 distance_to_mote = abs(pixel - floor(at));
	return (1.0 - step(1.0, distance_to_mote.x + distance_to_mote.y)) * (0.67 + 0.33 * sin(angle));
}

void fragment() {
	// Work in the 640 × 360 source art's pixels so motion keeps the existing grid.
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	float time = floor(TIME * 12.0) / 12.0;
	float left_leaves = region(pixel, vec2(369.0, 17.0), vec2(34.0, 24.0));
	float high_leaves = region(pixel, vec2(460.0, 12.0), vec2(37.0, 21.0));
	float right_leaves = region(pixel, vec2(612.0, 40.0), vec2(29.0, 25.0));
	float wind = 2.7 * left_leaves * sin(time * 1.11)
		+ 2.4 * high_leaves * sin(time * 1.2 + 1.0)
		+ 2.8 * right_leaves * sin(time * 1.01 + 2.1);
	vec2 motion = vec2(wind, wind * 0.56);

	vec2 first = vec2(405.5, 148.0);
	vec2 second = vec2(432.5, 184.0);
	vec2 third = vec2(590.5, 177.0);
	vec2 fourth = vec2(542.5, 234.0);
	motion += flame_motion(pixel, first, time, 0.0);
	motion += flame_motion(pixel, second, time, 1.8);
	motion += flame_motion(pixel, third, time, 3.7);
	motion += flame_motion(pixel, fourth, time, 5.1);
	float candle = candle_light(pixel, first, time, 0.0)
		+ candle_light(pixel, second, time, 1.8)
		+ candle_light(pixel, third, time, 3.7)
		+ candle_light(pixel, fourth, time, 5.1);

	vec2 crystal = vec2(511.0, 134.0);
	float rise = sin(time * 1.65);
	motion.y += 2.6 * rise * region(pixel, crystal, vec2(16.0, 24.0));
	float aura = region(pixel, crystal, vec2(31.0, 34.0)) * (0.5 + 0.5 * rise);
	float motes = orbit_mote(pixel, crystal, time * 1.35)
		+ orbit_mote(pixel, crystal, time * 1.35 + 3.14);
	vec2 sample_pixel = floor(pixel + motion + vec2(0.5)) + vec2(0.5);
	vec4 art = texture(TEXTURE, sample_pixel * TEXTURE_PIXEL_SIZE);
	vec3 light = vec3(0.04, 0.17, 0.35) * (0.39 * candle + 0.22 * aura + 0.93 * motes);
	COLOR = vec4(clamp(art.rgb + light * light_strength, vec3(0.0), vec3(1.0)), art.a) * backdrop_tint;
}
