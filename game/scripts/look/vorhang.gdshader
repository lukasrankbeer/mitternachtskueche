shader_type spatial;
render_mode cull_disabled;
// Spitzenvorhang (Löcher aus der Alphamaske) oder kariertes Geschirrtuch, oben fest, unten weht es.
uniform vec3 color : source_color = vec3(0.9, 0.88, 1.0);
uniform bool karo = false;
uniform vec2 repeat = vec2(1.0);
uniform sampler2D maske : repeat_enable, filter_linear_mipmap;

void vertex() {
	float free = UV.y * UV.y;
	float x = UV.x * 9.0;
	VERTEX.z += (sin(x + TIME * 0.9) * 0.07 + sin(x * 0.45 - TIME * 1.3) * 0.12) * (0.35 + free);
	VERTEX.x += sin(TIME * 0.7 + UV.y * 2.0) * 0.06 * free;
}

void fragment() {
	vec3 c = color;
	if (karo) {
		vec2 q = step(vec2(0.6), fract(UV * vec2(5.0, 7.0)));
		c = mix(vec3(0.86, 0.82, 0.88), color, (q.x + q.y) * 0.5);
	} else {
		ALPHA = texture(maske, UV * repeat).a;
		ALPHA_SCISSOR_THRESHOLD = 0.4;
	}
	ALBEDO = c * (0.85 + 0.15 * sin(UV.x * 40.0));
	ROUGHNESS = 0.9;
	BACKLIGHT = c * 0.5;
}
