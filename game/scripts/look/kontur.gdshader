shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, ambient_light_disabled;
// Kontur mit gleicher Breite auf dem Bildschirm, egal wie weit weg. Ihr Ton wandert wie Glut oder Reif.
uniform vec3 color : source_color = vec3(0.2, 0.03, 0.02);
uniform vec3 bright : source_color = vec3(0.0); // schwarz: einfarbig
uniform float pixels = 3.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 out_way = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	clip.xy += normalize(out_way.xy + 0.0001) * pixels / 540.0 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * clip.w;
	POSITION = clip;
}

void fragment() {
	float wave = 0.5 + 0.5 * sin(TIME * 3.0 + at.y * 9.0 + at.x * 5.0);
	ALBEDO = color + bright * wave;
}
