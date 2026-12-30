shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Zielrahmen: feine Linie, weiches Leuchten nach außen, ein Licht läuft herum.
uniform vec2 size;
uniform float margin = 0.45;
uniform vec3 color : source_color = vec3(0.957, 0.937, 0.812);
// Solange jemand die Kraft hält, färbt sich der Rahmen von hinten nach vorn, dazu die Fläche von der Mitte aus.
uniform float charge = 0.0;
uniform vec3 charge_color : source_color = vec3(1.0, 0.48, 0.12);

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
	vec2 way = abs(p) / (size * 0.5 - margin);
	float far = max(way.x, way.y);
	float filled = smoothstep(charge + 0.02, charge - 0.06, far) * (0.18 + 0.75 * smoothstep(charge - 0.3, charge, far));
	float round_way = abs(atan(p.x / size.x, -p.y / size.y)) / 3.1416;
	float lit = step(round_way, charge) * step(0.001, charge);
	float band = smoothstep(0.13, 0.07, abs(d));
	ALBEDO = mix(ALBEDO, charge_color * (band * 2.2 + glow * 0.9), lit);
	ALBEDO += charge_color * filled * 0.6 * step(0.001, charge);
}
