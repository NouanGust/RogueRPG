shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 void_color : source_color = vec4(0.02, 0.01, 0.04, 1.0);
uniform vec4 rim_color : source_color = vec4(0.42, 0.10, 0.58, 1.0);
uniform float swirl_strength : hint_range(0.0, 8.0) = 4.2;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float aspect = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.0001);
	centered.x *= aspect;

	float dist = length(centered);
	float angle = atan(centered.y, centered.x);
	float ripple = sin(angle * 6.0 - dist * 10.0 + progress * 8.0) * 0.035;
	float swirl_dist = dist + ripple * (1.0 - progress * 0.6);

	// Void consumes from outer edges inward toward the center as progress -> 1.0
	float max_r = length(vec2(0.5 * aspect, 0.5)) + 0.12;
	float cutoff = mix(max_r, -0.08, progress);

	float edge_width = 0.09;
	float void_mask = smoothstep(cutoff - edge_width, cutoff + 0.02, swirl_dist);
	float rim_mask = smoothstep(cutoff - edge_width * 1.6, cutoff, swirl_dist) * (1.0 - void_mask);

	vec3 col = mix(rim_color.rgb, void_color.rgb, void_mask);
	float alpha = clamp(void_mask + rim_mask * 0.85, 0.0, 1.0);
	if (progress <= 0.001) {
		alpha = 0.0;
	} else if (progress >= 0.999) {
		col = void_color.rgb;
		alpha = 1.0;
	}
	COLOR = vec4(col, alpha);
}
