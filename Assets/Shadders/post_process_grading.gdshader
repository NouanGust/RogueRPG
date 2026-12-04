shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float gamma : hint_range(0.5, 2.0, 0.01) = 1.18;
uniform float contrast : hint_range(0.5, 2.0, 0.01) = 1.12;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 1.16;
uniform float brightness : hint_range(0.5, 1.5, 0.01) = 1.0;

uniform vec4 shadow_tint : source_color = vec4(0.94, 0.97, 1.05, 1.0);
uniform vec4 highlight_tint : source_color = vec4(1.04, 1.01, 0.96, 1.0);

uniform float vignette_strength : hint_range(0.0, 1.0, 0.01) = 0.28;
uniform float vignette_softness : hint_range(0.1, 1.0, 0.01) = 0.65;

void fragment() {
	vec3 col = texture(screen_texture, SCREEN_UV).rgb;

	// 1. Correção de gamma (remove o aspecto lavado/leitoso do sRGB no Compatibility)
	col = pow(max(col, vec3(0.0)), vec3(gamma));

	// 2. Brilho e contraste
	col *= brightness;
	col = (col - 0.5) * contrast + 0.5;
	col = clamp(col, 0.0, 1.0);

	// 3. Saturação
	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(luma), col, saturation);

	// 4. Color grading sutil (sombras frias, luzes quentes)
	vec3 tint = mix(shadow_tint.rgb, highlight_tint.rgb, smoothstep(0.15, 0.85, luma));
	col *= tint;

	// 5. Vinheta suave nas bordas
	vec2 centered = SCREEN_UV - vec2(0.5);
	float dist = length(centered) * 1.41421356;
	float vig = smoothstep(vignette_softness, 1.25, dist);
	col *= 1.0 - vig * vignette_strength;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
