shader_type spatial;
// Quader der Küche: Oberfläche aus der Texturbäckerei, abgenutzte helle Kanten und Flecken.
uniform vec3 color : source_color;
uniform vec3 size;
uniform float tile = 4.0; // so viele Meter deckt eine Kachel der Textur
uniform sampler2D ton : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float ember = 0.0; // Glut in den Fugen der Textur
uniform sampler2D reif : repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float kaelte; // 0 Küche, 1 Kühlschrank
global uniform vec3 funke_ort;
global uniform vec3 eis_ort;
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 world;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Die Rundung gehört zu der Fläche, der sie am nächsten liegt.
	vec3 lean = abs(face);
	vec3 side = lean.y >= max(lean.x, lean.z) - 0.001 ? vec3(0.0, 1.0, 0.0) : lean.x > lean.z ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 plane = normalize(face);
	vec3 along = side.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 up = side.y > 0.5 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec2 at = vec2(dot(world, along), -dot(world, up));
	vec4 t = texture(ton, at / tile);
	vec4 r = texture(relief, at / tile);
	vec4 noise = texture(rauschen, at / 11.0);
	float worn = texture(rauschen, at / 2.3).g;

	vec3 c = color * t.rgb * 1.55 * mix(0.78, 1.16, noise.r);
	float rough = r.b;
	c *= mix(1.0, 0.72, noise.b * 0.7);
	rough = mix(rough, min(rough + 0.25, 1.0), noise.b);

	// Kanten: Licht fängt sich in der Fase, die Farbe ist dort abgegriffen.
	vec3 rim = size * 0.5 - abs(local) + side * 100.0;
	float near = min(rim.x, min(rim.y, rim.z));
	float edge = 1.0 - smoothstep(0.02, 0.05 + worn * 0.16, near);
	c = mix(c, c * 1.45 + color * 0.12 + 0.015, edge);
	// Kontur aus Feuer oder Eis: In der Küche sind die Ränder angesengt und glimmen, im Kühlschrank wächst Reif herein.
	float fern = clamp((texture(reif, at / 2.6).r - 0.52) * 3.2, 0.0, 1.0);
	float fray = near + (worn - 0.5) * 0.34 + (noise.g - 0.5) * 0.18;
	float singed = smoothstep(0.34, 0.08, fray);
	float line = smoothstep(0.05, 0.0, abs(fray - 0.3)) * smoothstep(0.35, 0.65, noise.r + 0.12);
	float breath = 0.65 + 0.35 * sin(TIME * 1.7 + world.x * 0.9 + world.z * 1.3 + noise.r * 9.0);
	vec3 glow = vec3(0.0);
	float warm = 1.0 - kaelte;
	c = mix(c, c * vec3(0.42, 0.36, 0.36), singed * warm * 0.75);
	glow += vec3(0.62, 0.085, 0.012) * line * breath * warm * 0.55;
	float rime = clamp(smoothstep(0.62, 0.02, fray) * (0.35 + fern) + smoothstep(0.2, 0.0, fray) * 0.45, 0.0, 1.0) * kaelte;
	c = mix(c, vec3(0.70, 0.88, 0.97), rime * 0.72);
	rough = mix(rough, 0.55, rime);
	// Glut in den Rissen, unten stärker als oben
	float seam = smoothstep(0.52, 0.16, t.a) * ember;
	glow += mix(vec3(0.75, 0.07, 0.008), vec3(1.0, 0.33, 0.05), seam * breath) * seam * breath * smoothstep(-0.1, 0.75, noise.r) * mix(1.0, 0.25, smoothstep(-size.y * 0.5, size.y * 0.5, local.y));
	// Wo die beiden stehen, antwortet der Boden: Eisblumen um den Würfel, ein Hauch Glut um Funke
	if (side.y > 0.5) {
		float e = length(world.xz - eis_ort.xz) + abs(world.y - eis_ort.y) * 1.5 + (worn - 0.5) * 0.7;
		float f = length(world.xz - funke_ort.xz) + abs(world.y - funke_ort.y) * 1.5 + (worn - 0.5) * 0.7;
		float ice = smoothstep(1.25, 0.35, e);
		c = mix(c, vec3(0.72, 0.92, 1.0), ice * (0.12 + fern * 0.75));
		rough = mix(rough, 0.2, ice * 0.6);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(texture(rauschen, at / 2.6 + 0.2).r - 0.5));
		glow += vec3(1.0, 0.22, 0.03) * vein * smoothstep(1.05, 0.3, f) * breath * 0.8;
	}
	if (side.y < 0.5) {
		c *= mix(0.55, 1.0, smoothstep(-size.y * 0.5, size.y * 0.5, local.y));
	}
	vec2 n = r.rg * 2.0 - 1.0;
	vec3 bumpy = normalize(along * n.x + up * n.y + plane * sqrt(max(1.0 - dot(n, n), 0.05)));
	NORMAL = normalize((VIEW_MATRIX * vec4(bumpy, 0.0)).xyz);
	// Zweifarbiges Randlicht: links kaltes Mondlicht, rechts Glutschein
	float rim2 = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	glow += mix(vec3(0.10, 0.26, 0.38), vec3(0.42, 0.11, 0.03) * warm, smoothstep(-0.5, 0.5, NORMAL.x)) * rim2 * 0.35;
	EMISSION = glow;
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	SPECULAR = 0.4;
	AO = r.a;
	AO_LIGHT_AFFECT = 0.4;
}
