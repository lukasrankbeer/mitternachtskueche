shader_type spatial;
// Quader der Küche: Oberfläche aus der Texturbäckerei, abgenutzte helle Kanten und Flecken.
uniform vec3 color : source_color;
uniform vec3 size;
uniform float tile = 4.0; // so viele Meter deckt eine Kachel der Textur
uniform sampler2D ton : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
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
	if (side.y < 0.5) {
		c *= mix(0.55, 1.0, smoothstep(-size.y * 0.5, size.y * 0.5, local.y));
	}
	vec2 n = r.rg * 2.0 - 1.0;
	vec3 bumpy = normalize(along * n.x + up * n.y + plane * sqrt(max(1.0 - dot(n, n), 0.05)));
	NORMAL = normalize((VIEW_MATRIX * vec4(bumpy, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	SPECULAR = 0.4;
	AO = r.a;
	AO_LIGHT_AFFECT = 0.4;
}
