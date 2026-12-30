shader_type spatial;
render_mode cull_back;
// Fell aus mehreren Schalen übereinander: Jede liegt etwas weiter außen und lässt nur die längeren Haare stehen.
uniform vec3 color : source_color;
uniform vec3 belly : source_color = vec3(0.9, 0.75, 0.6); // heller Bauch, Kinn und Pfoten
uniform float pale = 0.0; // ab welcher Höhe abwärts es heller wird, 0: nirgends
uniform float tile = 1.6;
uniform float shell = 0.0; // 0 Haut, 1 Haarspitzen
uniform float long_hair = 0.09;
uniform sampler2D ton : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = NORMAL;
	// Die Spitzen hängen etwas herunter und wehen kaum merklich.
	VERTEX += NORMAL * shell * long_hair + vec3(sin(TIME * 1.3 + VERTEX.y * 4.0) * 0.012, -0.03, 0.0) * shell * shell;
}

void fragment() {
	vec3 w = pow(abs(normalize(face)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = local / tile;
	vec4 t = texture(ton, p.zy) * w.x + texture(ton, p.xz) * w.y + texture(ton, p.xy) * w.z;
	if (shell > 0.0) {
		vec3 q = p * 3.1;
		float hair = texture(ton, q.zy).a * w.x + texture(ton, q.xz).a * w.y + texture(ton, q.xy).a * w.z;
		if (hair < 0.36 + shell * 0.34) discard;
	}
	float light = pale > 0.0 ? smoothstep(0.2, -0.25, normalize(local).y) * smoothstep(-0.3, 0.6, normalize(local).z) * pale : 0.0;
	ALBEDO = mix(color * t.rgb * 1.6, belly * (0.55 + t.a * 0.5), light) * mix(0.55, 1.15, shell);
	ROUGHNESS = 0.9;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = mix(vec3(0.10, 0.24, 0.34), vec3(0.42, 0.13, 0.04), smoothstep(-0.45, 0.45, NORMAL.x)) * rim * 0.45;
	RIM = 0.4;
}
