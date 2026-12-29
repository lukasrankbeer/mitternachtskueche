shader_type spatial;
render_mode cull_disabled;
// Leinenvorhang mit Spitzenkante (Löcher aus der Alphamaske) oder kariertes Geschirrtuch, oben fest, unten weht es.
uniform vec3 color : source_color = vec3(0.908, 0.949, 0.972);
uniform bool karo = false;
uniform vec2 repeat = vec2(1.0);
global uniform vec3 funke_ort;
global uniform vec3 eis_ort;
uniform sampler2D leinen : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leinen_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D maske : repeat_enable, filter_linear_mipmap;

void vertex() {
	float free = UV.y * UV.y;
	float x = UV.x * 9.0;
	VERTEX.z += (sin(x + TIME * 0.9) * 0.07 + sin(x * 0.45 - TIME * 1.3) * 0.12) * (0.35 + free);
	VERTEX.x += sin(TIME * 0.7 + UV.y * 2.0) * 0.06 * free;
	// Wer nah vorbeiläuft, drückt den Stoff zur Seite.
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 f = at - funke_ort - vec3(0.0, 0.6, 0.0); vec3 e = at - eis_ort - vec3(0.0, 0.6, 0.0);
	vec3 push = normalize(f + 0.001) * smoothstep(1.7, 0.4, length(f)) + normalize(e + 0.001) * smoothstep(1.7, 0.4, length(e));
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push * 0.45 * free, 0.0)).xyz;
}

void fragment() {
	vec3 c = color;
	if (karo) {
		vec2 q = step(vec2(0.6), fract(UV * vec2(5.0, 7.0)));
		c = mix(vec3(0.86, 0.82, 0.88), color, (q.x + q.y) * 0.5);
	} else {
		// Oben dichter Stoff mit einer Durchbruchreihe, nur unten Spitze
		float lace = texture(maske, UV * repeat).a;
		float open = max(smoothstep(0.74, 0.76, UV.y), step(abs(UV.y - 0.6), 0.035));
		ALPHA = mix(1.0, lace, open);
		ALPHA_SCISSOR_THRESHOLD = 0.4;
		c *= 0.94 + 0.06 * sin(UV.x * 420.0) * sin(UV.y * 900.0);
	}
	float fold = sin(UV.x * 27.0 + sin(UV.y * 3.0) * 0.6);
	ALBEDO = c * (0.72 + 0.28 * fold);
	ROUGHNESS = 0.9;
	BACKLIGHT = c * 0.5;
	// Gewebe, damit es nach Stoff aussieht und nicht nach Papier
	ALBEDO *= 0.55 + texture(leinen, UV * 3.0).r * 0.75;
	NORMAL_MAP = texture(leinen_n, UV * 3.0).rgb;
	NORMAL_MAP_DEPTH = 0.8;
}
