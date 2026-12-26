shader_type canvas_item;
// A simple CRT look written from scratch for Panku Console, MIT licensed like the rest of the project.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float curvature : hint_range(0.0, 0.5) = 0.12;
uniform float color_shift : hint_range(0.0, 5.0) = 1.2; // in pixels
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.35;
uniform float scanline_size : hint_range(2.0, 16.0) = 4.0; // in pixels
uniform float mask_strength : hint_range(0.0, 1.0) = 0.2;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.45;
uniform float brightness : hint_range(0.5, 3.0) = 1.4;

void fragment() {
	// Bulge: push the sampling point outwards the further it is from the center.
	vec2 centered = SCREEN_UV * 2.0 - 1.0;
	vec2 uv = centered * (1.0 + curvature * dot(centered, centered) * 0.5);
	// Keep the middle of each edge in place, so only the corners are cut.
	uv = uv / (1.0 + curvature * 0.5) * 0.5 + 0.5;

	// The three beams don't hit exactly the same spot.
	vec2 shift = vec2(color_shift * SCREEN_PIXEL_SIZE.x, 0.0);
	vec3 color;
	color.r = texture(screen_texture, uv - shift).r;
	color.g = texture(screen_texture, uv).g;
	color.b = texture(screen_texture, uv + shift).b;

	// Horizontal scanlines, slowly rolling down.
	float line = uv.y / SCREEN_PIXEL_SIZE.y / scanline_size - TIME * 0.5;
	color *= 1.0 - scanline_strength * (0.5 + 0.5 * cos(line * TAU));

	// Aperture grille: every third column favors one channel.
	int column = int(FRAGCOORD.x) % 3;
	vec3 mask = vec3(1.0 - mask_strength);
	mask[column] = 1.0;
	color *= mask;

	color *= 1.0 - vignette_strength * smoothstep(0.4, 1.9, dot(centered, centered));
	color *= brightness;

	// Black outside of the tube.
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	COLOR = vec4(color * inside.x * inside.y, 1.0);
}
