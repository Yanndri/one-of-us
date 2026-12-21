shader_type canvas_item;

// Fades a body or hand from its old colour to its new art when a character switches sides.
// FaceSprites puts this on for the change only, and moves "progress" from 0 to 1.

// Average colour, and how light and shadow change it, for the old art and the new art.
uniform vec3 old_average = vec3(0.553, 0.367, 0.861);
uniform vec3 old_shading = vec3(0.1);
uniform vec3 new_average = vec3(0.983, 0.726, 0.234);
uniform vec3 new_shading = vec3(0.1);
// On for the player: the old art was blue, recoloured to target_color (same as player_recolor).
uniform bool recolour = false;
uniform vec4 target_color : source_color = vec4(0.451, 0.561, 0.914, 1.0);
uniform vec4 base_color : source_color = vec4(0.451, 0.561, 0.914, 1.0);
// 0 looks like the old colour, 1 is the new art as it is.
uniform float progress : hint_range(0.0, 1.0) = 0.0;

varying vec4 tint;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-10)), d / (q.x + 1.0e-10), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void vertex() {
	// Modulate (fades, greying out) still applies on top.
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// How light or dark this pixel is in the new art, then the same shade in the old colours.
	float shade = (tex.g - new_average.g) / new_shading.g;
	vec3 old_look = clamp(old_average + old_shading * shade, 0.0, 1.0);
	if (recolour) {
		vec3 pixel = rgb_to_hsv(old_look);
		vec3 base = rgb_to_hsv(base_color.rgb);
		vec3 target = rgb_to_hsv(target_color.rgb);
		old_look = hsv_to_rgb(vec3(fract(pixel.x + target.x - base.x),
				clamp(pixel.y * target.y / max(base.y, 0.001), 0.0, 1.0),
				clamp(pixel.z * target.z / max(base.z, 0.001), 0.0, 1.0)));
	}
	COLOR = vec4(mix(old_look, tex.rgb, progress), tex.a) * tint;
}
