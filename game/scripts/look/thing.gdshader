shader_type spatial;
render_mode depth_draw_always;
// Oberfläche der Dinge. Beim Wechsel frisst sich der neue Zustand vom Auslöser aus als ausgefranste Maske über den alten.
// Heiß flimmert, kalt glitzert, damit die Farbe nie der einzige Hinweis ist.
// 0 schlicht, 1 Wasser, 2 Eis, 3 heiß, 4 abgekühlt, 5 Butter und Käse, 7 Glas, 8 geschmolzen
uniform vec3 color : source_color;
uniform int look = 0;
uniform float alpha = 1.0;
uniform vec3 old_color : source_color;
uniform int old_look = 0;
uniform float old_alpha = 1.0;
uniform float change = 1.0;
uniform vec3 origin;
uniform vec3 size;
uniform float cracks = 0.0;
uniform sampler2D wellen : repeat_enable, filter_linear_mipmap;
uniform sampler2D wellen_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D eis : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D eis_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stoff : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stoff_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
global uniform vec3 funke_ort;
global uniform vec3 eis_ort;
varying vec3 world;
varying vec3 local;
varying vec3 face;

struct Skin { vec3 c; vec3 glow; float rough; float a; vec2 n; };

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }

// Ringe um eine Figur, die im Wasser steht
vec3 ripple(vec3 who, vec2 at) {
	vec2 way = at - who.xz;
	float d = length(way);
	float there = smoothstep(2.2, 0.3, d) * step(abs(who.y - world.y), 0.8);
	float w = sin(d * 11.0 - TIME * 9.0) * there;
	return vec3(way / max(d, 0.01) * w * 0.35, max(w, 0.0) * there);
}

Skin skin(int which, vec3 tint, float see, vec2 at) {
	Skin s;
	s.c = tint; s.glow = vec3(0.0); s.rough = 0.6; s.a = see; s.n = vec2(0.0);
	vec4 noise = texture(rauschen, at / 5.0);
	vec2 rim2 = size.xz * 0.5 - abs(local.xz);
	float rim = min(rim2.x, rim2.y);
	if (which == 1) {
		vec2 a = texture(wellen_n, at / 5.0 + vec2(TIME * 0.018, TIME * 0.025)).rg - 0.5;
		vec2 b = texture(wellen_n, at / 3.1 - vec2(TIME * 0.03, TIME * 0.012)).rg - 0.5;
		s.n = (a + b) * 0.9;
		float light = min(texture(wellen, at / 4.5 + s.n * 0.10 + TIME * 0.012).r, texture(wellen, at / 5.7 - s.n * 0.10 - TIME * 0.010).r + 0.12);
		vec3 ring = ripple(funke_ort, at) + ripple(eis_ort, at);
		s.n += ring.xy;
		float foam = smoothstep(0.34, 0.0, rim + (texture(rauschen, at / 1.7 + TIME * 0.02).g - 0.5) * 0.5 + sin(TIME * 1.4 + at.x + at.y) * 0.05);
		foam = clamp(foam * 0.7 + ring.z * 0.5, 0.0, 1.0);
		s.c = mix(tint * mix(0.38, 0.75, noise.r), vec3(0.5, 0.85, 1.0), light * 0.6);
		s.c = mix(s.c, vec3(0.85, 0.96, 1.0), foam);
		s.glow = vec3(0.1, 0.32, 0.42) * light * 0.5;
		s.rough = 0.06 + foam * 0.5;
		s.a = mix(see * 0.9, 1.0, foam);
	} else if (which == 2) {
		vec4 t = texture(eis, at / 4.0);
		vec4 r = texture(eis_n, at / 4.0);
		float deep = texture(eis, at / 4.0 + 0.13).r;
		float frost = smoothstep(0.7, 0.0, rim + (noise.g - 0.5) * 0.9);
		s.n = (r.rg - 0.5) * 2.0;
		s.c = mix(tint * (0.3 + deep * 0.5), vec3(0.95, 1.0, 1.0), clamp(t.r * t.r * 0.7 + frost * 0.6, 0.0, 1.0));
		float torn = smoothstep(0.52, 0.72, texture(eis, at / 2.2 + 0.4).r);
		s.c = mix(s.c, tint * 0.25, torn * cracks);
		float spark = hash(floor(at * 9.0));
		s.glow = vec3(0.7, 0.95, 1.0) * step(0.985, spark) * smoothstep(0.35, 0.05, length(fract(at * 9.0) - 0.5)) * pow(max(sin(TIME * 2.5 + spark * 900.0), 0.0), 8.0) * 2.4 + tint * 0.1;
		s.rough = r.b + frost * 0.5;
	} else if (which == 3 || which == 4) {
		float coil = smoothstep(-0.3, 0.6, sin(at.y * 6.2832 + sin(at.x * 1.2) * 0.8));
		float flow = texture(rauschen, at / 3.0 + vec2(TIME * 0.05, -TIME * 0.03)).r;
		s.n = vec2(0.0, cos(at.y * 6.2832 + sin(at.x * 1.2) * 0.8) * 0.45);
		if (which == 3) {
			s.glow = mix(vec3(0.12, 0.012, 0.008), tint * mix(0.55, 1.5, flow), coil) * (0.95 + 0.12 * sin(TIME * 3.0 + at.x));
			s.glow += vec3(1.0, 0.6, 0.15) * smoothstep(0.62, 0.78, flow) * coil * 0.8;
			s.c = vec3(0.02);
		} else {
			s.c = mix(tint * 0.5, tint * 1.5, coil) * mix(0.7, 1.2, noise.g);
			s.glow = vec3(1.0, 0.2, 0.01) * coil * cracks * 0.6;
			s.rough = 0.35;
		}
	} else if (which == 5 || which == 8) {
		vec2 uv = at / 2.6 + (which == 8 ? texture(wellen_n, at / 4.0 + TIME * 0.03).rg * 0.12 : vec2(0.0));
		vec4 t = texture(stoff, uv);
		vec4 r = texture(stoff_n, uv);
		s.c = tint * t.rgb * 1.2;
		s.n = (r.rg - 0.5) * (which == 8 ? 0.8 : 1.8);
		s.rough = which == 8 ? 0.06 : r.b;
		s.glow = tint * 0.05;
	} else if (which == 7) {
		float streak = smoothstep(0.47, 0.5, fract((at.x + local.y) * 0.22)) * smoothstep(0.58, 0.55, fract((at.x + local.y) * 0.22));
		s.c = mix(tint, vec3(1.0), streak * 0.5);
		s.a = clamp(see + streak * 0.14 + noise.b * 0.06, 0.0, 1.0);
		s.glow = tint * cracks * 0.3;
		s.rough = 0.05;
	}
	return s;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 side = abs(face);
	vec3 along = side.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 up = side.y > 0.5 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec2 at = side.y > 0.5 ? world.xz : vec2(dot(world, along), -world.y);
	Skin s = skin(look, color, alpha, at);
	if (change < 1.0) {
		float reach = length(size) * 1.15;
		float front = distance(world.xz, origin.xz) / reach + (texture(rauschen, at / 3.0).r - 0.5) * 0.35 + (texture(rauschen, at / 1.1).g - 0.5) * 0.12;
		float part = change * 1.5 - 0.25;
		float new_here = smoothstep(part + 0.03, part - 0.03, front);
		float seam = smoothstep(0.09, 0.0, abs(front - part));
		Skin o = skin(old_look, old_color, old_alpha, at);
		s.c = mix(o.c, s.c, new_here);
		s.glow = mix(o.glow, s.glow, new_here) + mix(vec3(0.6, 0.95, 1.0), vec3(1.0, 0.5, 0.1), look == 3 || look == 8 || look == 1 ? 1.0 : 0.0) * seam * 0.9;
		s.rough = mix(o.rough, s.rough, new_here);
		s.a = mix(o.a, s.a, new_here);
		s.n = mix(o.n, s.n, new_here);
	}
	vec3 rim = size * 0.5 - abs(local) + side * 100.0;
	vec3 bend = (1.0 - smoothstep(vec3(0.0), vec3(0.12), rim)) * sign(local);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(face + along * s.n.x + up * s.n.y + bend * 0.7), 0.0)).xyz);
	ALBEDO = s.c;
	EMISSION = s.glow;
	ROUGHNESS = clamp(s.rough, 0.05, 1.0);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALPHA = clamp(s.a + (look == 7 ? fresnel * 0.4 : 0.0), 0.0, 1.0);
}
