shader_type canvas_item;
// Worn VHS: faint scan lines, colour bleed at the edges, a rolling tracking band.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
void fragment() {
	vec2 uv = SCREEN_UV;
	float edge = pow(abs(uv.x - 0.5) * 2.0, 2.0);
	float band = smoothstep(0.985, 1.0, sin(uv.y * 5.0 + TIME * 0.6));
	uv.x += band * 0.002;
	float s = SCREEN_PIXEL_SIZE.x * (edge * 1.2 + band);
	vec3 c = vec3(texture(screen, uv + vec2(s, 0.0)).r, texture(screen, uv).g, texture(screen, uv - vec2(s, 0.0)).b);
	c *= 1.0 - 0.07 * mod(floor(FRAGCOORD.y), 2.0);
	c += band * 0.035;
	c *= 1.0 - 0.22 * dot(SCREEN_UV - 0.5, SCREEN_UV - 0.5) * 2.0;
	COLOR = vec4(c, 1.0);
}
