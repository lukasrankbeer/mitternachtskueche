shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Zielrahmen: feine Linie, weiches Leuchten nach außen, ein Licht läuft herum.
uniform vec2 size;
uniform float margin = 0.45;
uniform vec3 color : source_color = vec3(0.957, 0.937, 0.812);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 half_size = size * 0.5 - margin - 0.1;
	vec2 q = abs(p) - half_size;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.1;
	float line = smoothstep(0.055, 0.02, abs(d));
	float glow = exp(-abs(d) * 9.0) * smoothstep(margin, margin * 0.4, d);
	float round_trip = atan(p.y / size.y, p.x / size.x) / 6.2832;
	float runner = pow(0.5 + 0.5 * cos((round_trip * 2.0 - TIME * 0.45) * 6.2832), 8.0);
	float beat = 0.85 + 0.15 * sin(TIME * 4.0);
	ALBEDO = color * (line * (0.75 + runner * 1.2) + glow * (0.22 + runner * 0.5)) * beat;
}
