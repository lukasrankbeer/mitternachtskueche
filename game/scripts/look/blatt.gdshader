shader_type spatial;
render_mode cull_disabled;
// Blätter: Umriss aus der Alphamaske, Wind, und sie weichen den Figuren aus.
uniform vec3 color : source_color = vec3(0.3, 0.55, 0.3);
uniform sampler2D maske : source_color, filter_linear_mipmap;
global uniform vec3 funke_ort;
global uniform vec3 eis_ort;
varying float tip;

vec3 away(vec3 who, vec3 at) {
	vec3 way = at - who;
	return normalize(way + vec3(0.001)) * smoothstep(2.0, 0.4, length(way)) * 0.35;
}

void vertex() {
	tip = 1.0 - UV.y;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = float(INSTANCE_ID) * 1.7;
	at += (vec3(sin(TIME * 1.3 + phase), sin(TIME * 2.1 + phase) * 0.4, cos(TIME * 1.1 + phase * 0.7)) * 0.07 + away(funke_ort, at) + away(eis_ort, at)) * tip;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec4 m = texture(maske, UV);
	ALBEDO = color * m.rgb * mix(0.7, 1.25, tip) * COLOR.rgb;
	ALPHA = m.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.55;
	BACKLIGHT = color * 0.6;
}
