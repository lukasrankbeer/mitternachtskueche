shader_type sky;
// Wird nie direkt gezeigt. Aus diesem Bild der Küche kommen Umgebungslicht und Spiegelungen auf Eis, Metall und Glas.
uniform vec3 above : source_color = vec3(0.496, 0.288, 0.231);
uniform vec3 below : source_color = vec3(0.163, 0.081, 0.067);
uniform vec3 moon : source_color = vec3(0.834, 0.922, 0.976);
uniform vec3 lamp : source_color = vec3(1.0, 0.72, 0.42);

float pane(vec2 at, vec2 half_size) {
	vec2 d = smoothstep(half_size, half_size - 0.05, abs(at));
	return d.x * d.y;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(below, above, smoothstep(-0.35, 0.75, d.y));
	// Fenster links oben mit Kreuz, daneben ein Streifen Licht aus dem Flur
	vec2 w = vec2(d.z, d.y - 0.62) / max(-d.x, 0.05);
	float window = step(d.x, -0.05) * (pane(w - vec2(0.26, 0.24), vec2(0.21, 0.19)) + pane(w - vec2(-0.26, 0.24), vec2(0.21, 0.19)) + pane(w - vec2(0.26, -0.2), vec2(0.21, 0.19)) + pane(w - vec2(-0.26, -0.2), vec2(0.21, 0.19)));
	c += moon * window * 5.0;
	vec2 door = vec2(d.z - 0.2, d.y - 0.12) / max(d.x, 0.05);
	c += lamp * step(0.05, d.x) * pane(door, vec2(0.3, 0.42)) * 1.6;
	c += moon * smoothstep(0.9, 1.0, d.y) * 0.5;
	COLOR = c;
}
