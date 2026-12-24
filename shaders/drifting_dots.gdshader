shader_type canvas_item;

// The slowly drifting pattern of the background. The dots are the player's shape. The pattern, the colours, the
// mood and the relief circle are set by background.gd. Tune the rest under Shader Parameters.
// 0 dots, 1 stripes, 2 checks, 3 confetti, 4 plain.
uniform int pattern : hint_range(0, 4) = 0;
uniform vec4 base_color : source_color = vec4(0.25, 0.62, 0.66, 1.0);
uniform vec4 dot_color : source_color = vec4(1.0, 1.0, 1.0, 0.13);
// The dots are this picture's outline.
uniform sampler2D dot_shape : filter_linear_mipmap, repeat_disable;
// How many dots down the screen, how big they are (1 fills the space between them), and how fast they drift.
uniform float grid = 15.0;
uniform float dot_size = 0.42;
uniform vec2 drift = vec2(0.015, 0.01);
// The other patterns: how many stripes or checks fit in the space of ten dots, and how strong they are next to the dots.
uniform float stripes = 5.0;
uniform float checks = 7.0;
uniform float wide_strength : hint_range(0.0, 1.0) = 0.6;
// Confetti: how big the pieces are, how strong their colours are, and how much of the space has one.
uniform vec2 confetti_size = vec2(0.17, 0.08);
uniform float confetti_strength : hint_range(0.0, 1.0) = 0.42;
uniform float confetti_amount : hint_range(0.0, 1.0) = 0.6;
// Goes to 1 on each beat and fades back to 0 (set by StageEffects): the dots grow and brighten.
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_size = 0.12;
uniform float pulse_brightness = 0.08;
// 1 is a good mood. 0 is the worst: greyer and a little darker.
uniform float mood : hint_range(0.0, 1.0) = 1.0;
uniform float worst_grey = 0.65;
uniform float worst_dark = 0.22;
// Inside this circle (its size is in screen heights) you already see the next mood.
uniform vec2 relief_center = vec2(0.5, 0.2);
uniform float relief_radius = 0.0;
uniform float relief_mood : hint_range(0.0, 1.0) = 1.0;

float dots(vec2 uv) {
	// Offset every other row for a nicer pattern.
	uv.x += step(1.0, mod(floor(uv.y), 2.0)) * 0.5;
	vec2 cell = fract(uv) - 0.5;
	vec2 spot = cell / (dot_size + pulse * pulse_size) + 0.5;
	vec2 inside = step(vec2(0.0), spot) * step(spot, vec2(1.0));
	return textureLod(dot_shape, spot, 1.0).a * inside.x * inside.y;
}

// Goes up and down between 0 and 1 once for every 1 of x, with edges as soft as one pixel.
float bands(float x, float wide, float pixel) {
	return smoothstep(-pixel, pixel, wide * 0.5 - abs(fract(x) - 0.5));
}

float hash(vec2 cell) {
	return fract(sin(dot(mod(cell, 289.0), vec2(12.9898, 78.233))) * 43758.5453);
}

// One little piece of paper in every cell, each with its own place, turn and colour.
vec4 confetti(vec2 uv, float pixel) {
	vec2 cell = floor(uv);
	float turn = hash(cell) * 6.283 + TIME * (hash(cell + 7.0) - 0.5);
	vec2 place = (vec2(hash(cell + 3.0), hash(cell + 5.0)) - 0.5) * 0.56;
	vec2 from = fract(uv) - 0.5 - place;
	from = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * from;
	vec2 edge = smoothstep(vec2(-pixel), vec2(pixel), confetti_size * (1.0 + pulse * pulse_size * 2.0) - abs(from));
	vec3 paper = 0.72 + 0.28 * cos(6.283 * (hash(cell + 11.0) + vec3(0.0, 0.33, 0.67)));
	return vec4(paper, edge.x * edge.y * step(hash(cell + 13.0), confetti_amount));
}

void fragment() {
	// Keep dots round on a wide screen.
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 uv = (UV + TIME * drift) * aspect * grid;
	// The size of one pixel, in dots.
	float pixel = SCREEN_PIXEL_SIZE.y * grid;
	vec3 ink = dot_color.rgb;
	float strength = dot_color.a + pulse * pulse_brightness;
	float dot_mask = 0.0;
	if (pattern == 0) {
		dot_mask = dots(uv);
	} else if (pattern == 1) {
		float many = stripes * 0.1;
		dot_mask = bands((uv.x + uv.y) * many, 0.5 + pulse * pulse_size * 0.5, pixel * many * 1.4) * wide_strength;
	} else if (pattern == 2) {
		float many = checks * 0.1 * 0.5;
		float across = bands(uv.x * many, 0.5, pixel * many);
		float down = bands(uv.y * many, 0.5, pixel * many);
		dot_mask = (across + down - 2.0 * across * down) * wide_strength;
	} else if (pattern == 3) {
		vec4 piece = confetti(uv, pixel);
		ink = piece.rgb;
		dot_mask = piece.a;
		strength = confetti_strength + pulse * pulse_brightness;
	}
	vec3 colour = base_color.rgb;
	float away = length((UV - relief_center) * aspect);
	float relief = relief_radius > 0.0 ? 1.0 - smoothstep(relief_radius - 0.12, relief_radius, away) : 0.0;
	float gloom = 1.0 - mix(mood, relief_mood, relief);
	vec3 grey = vec3(dot(colour, vec3(0.3, 0.59, 0.11)));
	colour = mix(colour, grey, gloom * worst_grey) * (1.0 - gloom * worst_dark);
	COLOR = vec4(mix(colour, ink, dot_mask * strength), 1.0);
}
