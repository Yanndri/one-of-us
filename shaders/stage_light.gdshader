shader_type canvas_item;

// Darkens the screen for stage moods. Lets everything through when both strengths are 0.
// vignette: dark edges that close in (0 = none, 1 = strongest).
// spot_strength: everything outside the spotlight gets darker (0 = no spotlight).
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
uniform vec4 vignette_color : source_color = vec4(0.05, 0.0, 0.08, 1.0);
uniform vec2 spot_center = vec2(0.5, 0.5);
uniform float spot_radius = 0.16;
uniform float spot_softness = 0.12;
uniform float spot_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	// Vignette: the closer to the edge, the darker. Stronger values reach further in.
	vec2 from_middle = (SCREEN_UV - 0.5) * 2.0;
	float edge = length(from_middle * vec2(1.0, 0.85));
	float inner = mix(1.4, 0.45, vignette);
	float vig = smoothstep(inner, inner + 0.6, edge) * vignette;
	// Spotlight: a soft circle that stays bright.
	// Measured in screen heights, so the circle stays round on a wide screen.
	float d = length(vec2((SCREEN_UV.x - spot_center.x) * aspect.x, SCREEN_UV.y - spot_center.y));
	float spot = smoothstep(spot_radius, spot_radius + spot_softness, d) * spot_strength;
	float dark = clamp(max(vig, spot), 0.0, 1.0);
	COLOR = vec4(vignette_color.rgb, dark);
}
