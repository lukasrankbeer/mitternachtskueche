shader_type spatial;
render_mode cull_disabled;
// Runde und gedrehte Sachen: Textur von drei Seiten, fest am Gegenstand.
uniform vec3 color : source_color;
uniform float tile = 2.0;
uniform float polish = 1.0; // unter 1 glänzt es mehr
uniform float metal = 0.0;
uniform float glow = 0.0;
uniform float ember = 0.0; // Glut in den Fugen der Textur
global uniform float kaelte;
uniform sampler2D ton : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 w = pow(abs(normalize(face)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = local / tile;
	vec4 t = texture(ton, p.zy) * w.x + texture(ton, p.xz) * w.y + texture(ton, p.xy) * w.z;
	vec4 rx = texture(relief, p.zy);
	vec4 ry = texture(relief, p.xz);
	vec4 rz = texture(relief, p.xy);
	vec3 n = vec3(0.0, rx.g * 2.0 - 1.0, rx.r * 2.0 - 1.0) * w.x + vec3(ry.r * 2.0 - 1.0, 0.0, 1.0 - ry.g * 2.0) * w.y + vec3(rz.rg * 2.0 - 1.0, 0.0) * w.z;
	NORMAL = normalize((mat3(VIEW_MATRIX * MODEL_MATRIX) * (normalize(face) + n * 0.8)));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = color * t.rgb * 1.5;
	float seam = smoothstep(0.52, 0.16, t.a) * ember;
	float breath = 0.7 + 0.3 * sin(TIME * 2.1 + local.x * 3.0 + local.y * 4.0);
	// Zweifarbiges Randlicht: links kaltes Mondlicht, rechts Glutschein
	float rim2 = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = color * glow + vec3(1.0, 0.2, 0.025) * seam * breath
		+ mix(vec3(0.12, 0.34, 0.5), mix(vec3(0.6, 0.15, 0.035), vec3(0.2, 0.42, 0.55), kaelte), smoothstep(-0.45, 0.45, NORMAL.x)) * rim2 * 0.4;
	ROUGHNESS = clamp((rx.b * w.x + ry.b * w.y + rz.b * w.z) * polish, 0.08, 1.0);
	METALLIC = metal;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
