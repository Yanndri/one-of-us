shader_type canvas_item;

// Soft light on a box, like the light on the bodies: a bit lighter at the top, a bit darker at the bottom, and a
// thin bright edge along the top. Put it on a Panel, a Button or a ColorRect. The box keeps its own colours.

// How much lighter the top is, and how much darker the bottom.
uniform float light : hint_range(0.0, 0.5) = 0.10;
uniform float shade : hint_range(0.0, 0.5) = 0.10;
// The bright edge along the top: how bright, and how thick in pixels.
uniform float edge_light : hint_range(0.0, 1.0) = 0.22;
uniform float edge_size : hint_range(0.0, 20.0) = 3.0;
// How round the corners are, in pixels. Use the same number as the box's own style.
uniform float corner : hint_range(0.0, 200.0) = 12.0;
// On for a ColorRect, which has no round corners of its own.
uniform bool cut_corners = false;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

// How far outside the round box a spot is, in pixels (below 0 is inside).
float outside(vec2 spot, vec2 size) {
	float round_by = min(corner, min(size.x, size.y) * 0.5);
	vec2 from_corner = abs(spot - size * 0.5) - size * 0.5 + round_by;
	return length(max(from_corner, 0.0)) + min(max(from_corner.x, from_corner.y), 0.0) - round_by;
}

void fragment() {
	// The box's size in pixels, worked out from how fast the place and the UV change.
	vec2 size = fwidth(place) / max(fwidth(UV), vec2(0.000001));
	vec2 spot = UV * size;
	float blur = max(fwidth(spot.x) + fwidth(spot.y), 0.0001) * 0.5;
	float inside = 1.0 - smoothstep(-blur, blur, outside(spot, size));
	float inside_lower = 1.0 - smoothstep(-blur, blur, outside(spot - vec2(0.0, edge_size), size));
	vec3 rgb = COLOR.rgb * (1.0 + mix(light, -shade, clamp(UV.y, 0.0, 1.0)));
	rgb = mix(rgb, vec3(1.0), inside * (1.0 - inside_lower) * edge_light);
	COLOR.rgb = clamp(rgb, 0.0, 1.0);
	if (cut_corners) {
		COLOR.a *= inside;
	}
}
