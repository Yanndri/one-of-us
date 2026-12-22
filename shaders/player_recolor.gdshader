shader_type canvas_item;

// Recolours the blue Kenney body and hand art to any colour, keeping its light and shadow.
// Each pixel keeps its brightness and saturation relative to base_color, and takes target_color's hue.

// The colour the player picked.
uniform vec4 target_color : source_color = vec4(0.451, 0.561, 0.914, 1.0);
// The average colour of the blue art that is being recoloured.
uniform vec4 base_color : source_color = vec4(0.451, 0.561, 0.914, 1.0);
// Off shows the art as it is (used in the "one of us" ending, where the purple art takes over).
uniform bool active = true;
// 1 takes all the colour away (the voted-out).
uniform float grey : hint_range(0.0, 1.0) = 0.0;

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
	// Modulate (fades, greying out) still applies on top of the new colour.
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 rgb = tex.rgb;
	if (active) {
		vec3 pixel = rgb_to_hsv(tex.rgb);
		vec3 base = rgb_to_hsv(base_color.rgb);
		vec3 target = rgb_to_hsv(target_color.rgb);
		float hue = fract(pixel.x + target.x - base.x);
		float sat = clamp(pixel.y * target.y / max(base.y, 0.001), 0.0, 1.0);
		float val = clamp(pixel.z * target.z / max(base.z, 0.001), 0.0, 1.0);
		rgb = hsv_to_rgb(vec3(hue, sat, val));
	}
	rgb = mix(rgb, vec3(dot(rgb, vec3(0.3, 0.59, 0.11)) * 0.72 + 0.16), grey);
	COLOR = vec4(rgb, tex.a) * tint;
}
