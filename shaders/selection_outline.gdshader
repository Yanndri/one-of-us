shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(1.0);
uniform float outline_width : hint_range(1.0, 24.0) = 2.0;
varying vec4 sprite_color;
// The same as player_recolor.gdshader, so whoever is selected keeps their own colour (Selection copies them).
uniform bool active = false;
uniform vec4 target_color : source_color = vec4(1.0);
uniform vec4 base_color : source_color = vec4(0.451, 0.561, 0.914, 1.0);
uniform float grey : hint_range(0.0, 1.0) = 0.0;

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
	sprite_color = COLOR;
	// Make room outside the sprite rectangle, including textures with no padding.
	VERTEX += (UV * 2.0 - 1.0) * outline_width;
}

vec4 sample_sprite(sampler2D tex, vec2 uv) {
	// Read the picture first, always: skipping it outside the edges draws a thin dotted box.
	vec4 colour = texture(tex, uv);
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return colour * inside.x * inside.y;
}

void fragment() {
	vec2 padding = TEXTURE_PIXEL_SIZE * outline_width;
	vec2 uv = UV * (vec2(1.0) + padding * 2.0) - padding;
	vec4 base = sample_sprite(TEXTURE, uv);
	if (active) {
		vec3 pixel = rgb_to_hsv(base.rgb);
		vec3 from = rgb_to_hsv(base_color.rgb);
		vec3 to = rgb_to_hsv(target_color.rgb);
		base.rgb = hsv_to_rgb(vec3(fract(pixel.x + to.x - from.x),
				clamp(pixel.y * to.y / max(from.y, 0.001), 0.0, 1.0),
				clamp(pixel.z * to.z / max(from.z, 0.001), 0.0, 1.0)));
	}
	base.rgb = mix(base.rgb, vec3(dot(base.rgb, vec3(0.3, 0.59, 0.11)) * 0.72 + 0.16), grey);
	float border_alpha = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			border_alpha = max(border_alpha, sample_sprite(TEXTURE, uv + vec2(float(x), float(y)) * padding).a);
		}
	}
	float alpha = max(base.a, border_alpha * outline_color.a);
	vec3 rgb = mix(outline_color.rgb, base.rgb, base.a / max(alpha, 0.0001));
	COLOR = vec4(rgb, alpha) * sprite_color;
}
