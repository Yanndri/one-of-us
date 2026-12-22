shader_type canvas_item;

// Slowly drifting dots for the background, in the player's shape. The colours, the mood and the relief
// circle are set by background.gd. Tune the dots under Shader Parameters.
uniform vec4 base_color : source_color = vec4(0.25, 0.62, 0.66, 1.0);
uniform vec4 dot_color : source_color = vec4(1.0, 1.0, 1.0, 0.13);
// The dots are this picture's outline.
uniform sampler2D dot_shape : filter_linear_mipmap, repeat_disable;
// How many dots down the screen, how big they are (1 fills the space between them), and how fast they drift.
uniform float grid = 15.0;
uniform float dot_size = 0.42;
uniform vec2 drift = vec2(0.015, 0.01);
// Goes to 1 on each beat and fades back to 0 (set by StageEffects): the dots grow and brighten.
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_size = 0.12;
uniform float pulse_brightness = 0.08;
// 1 is a good mood. 0 is the worst: greyer and a little darker.
uniform float mood : hint_range(0.0, 1.0) = 1.0;
uniform float worst_grey = 0.65;
uniform float worst_dark = 0.22;
// Inside this circle (its size is in screen heights) the mood is good again, with a glow on top.
uniform vec2 relief_center = vec2(0.5, 0.2);
uniform float relief_radius = 0.0;
uniform float relief_glow = 0.0;

void fragment() {
	// Keep dots round on a wide screen.
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 uv = (UV + TIME * drift) * aspect * grid;
	// Offset every other row for a nicer pattern.
	uv.x += step(1.0, mod(floor(uv.y), 2.0)) * 0.5;
	vec2 cell = fract(uv) - 0.5;
	vec2 spot = cell / (dot_size + pulse * pulse_size) + 0.5;
	vec2 inside = step(vec2(0.0), spot) * step(spot, vec2(1.0));
	float dot_mask = textureLod(dot_shape, spot, 1.0).a * inside.x * inside.y;
	vec3 colour = base_color.rgb;
	float away = length((UV - relief_center) * aspect);
	float relief = relief_radius > 0.0 ? 1.0 - smoothstep(relief_radius - 0.12, relief_radius, away) : 0.0;
	float gloom = (1.0 - mood) * (1.0 - relief);
	vec3 grey = vec3(dot(colour, vec3(0.3, 0.59, 0.11)));
	colour = mix(colour, grey, gloom * worst_grey) * (1.0 - gloom * worst_dark);
	colour = mix(colour, vec3(1.0), relief * relief_glow);
	COLOR = vec4(mix(colour, dot_color.rgb, dot_mask * (dot_color.a + pulse * pulse_brightness)), 1.0);
}
