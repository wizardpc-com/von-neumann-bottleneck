shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D display_texture : source_color, filter_linear;
uniform vec4 screen_bounds;
varying vec2 display_uv;

void vertex() {
	display_uv = (VERTEX.xy - screen_bounds.xy) / screen_bounds.zw;
	display_uv.y = 1.0 - display_uv.y;
}

void fragment() {
	// Live SubViewport textures have no mip chain. Average four subpixel
	// positions in the projected plane only while the screen is minified.
	vec2 dx = dFdx(display_uv);
	vec2 dy = dFdy(display_uv);
	vec2 resolution = vec2(textureSize(display_texture, 0));
	if (max(length(dx * resolution), length(dy * resolution)) > 1.5) {
		vec2 a = (dx + dy) * 0.25;
		vec2 b = (dx - dy) * 0.25;
		ALBEDO = 0.25 * (
			texture(display_texture, display_uv - a).rgb +
			texture(display_texture, display_uv + a).rgb +
			texture(display_texture, display_uv - b).rgb +
			texture(display_texture, display_uv + b).rgb);
	} else {
		ALBEDO = texture(display_texture, display_uv).rgb;
	}
}
