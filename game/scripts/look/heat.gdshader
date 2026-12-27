shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Glühende Luft: Flammenvorhang (carpet = 0) oder glühender Boden dahinter (carpet = 1).
uniform float carpet = 0.0;
uniform float shift = 0.0;

float wave(float x) {
	return sin(x * 9.0 + TIME * 3.1 + shift) * 0.5 + sin(x * 17.0 - TIME * 4.3 + shift * 2.0) * 0.3 + sin(x * 31.0 + TIME * 6.7) * 0.2;
}

void fragment() {
	float up = 1.0 - UV.y;
	float edge = 0.62 + 0.24 * wave(UV.x);
	float flame = smoothstep(edge, edge - 0.28, up) * 0.75;
	vec3 hot = mix(vec3(1.0, 0.62, 0.12), vec3(1.0, 0.2, 0.02), smoothstep(0.0, 0.7, up));
	float glow = (0.55 + 0.15 * wave(UV.x + UV.y * 2.0)) * smoothstep(1.0, 0.1, UV.y);
	ALBEDO = mix(hot, vec3(1.0, 0.3, 0.04), carpet);
	ALPHA = clamp(mix(flame, glow, carpet), 0.0, 1.0);
}
