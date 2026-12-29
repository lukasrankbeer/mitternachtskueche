shader_type spatial;
render_mode cull_disabled;
// Runde und gedrehte Sachen: Textur von drei Seiten, fest am Gegenstand.
uniform vec3 color : source_color;
uniform float tile = 2.0;
uniform float polish = 1.0; // unter 1 glänzt es mehr
uniform float metal = 0.0;
uniform float glow = 0.0;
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
	EMISSION = color * glow;
	ROUGHNESS = clamp((rx.b * w.x + ry.b * w.y + rz.b * w.z) * polish, 0.08, 1.0);
	METALLIC = metal;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
