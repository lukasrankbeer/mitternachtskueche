shader_type spatial;
// Fliesen oder Holzdielen mit hellem Rand an begehbaren Kanten.
uniform vec3 color : source_color;
uniform vec3 size;
uniform int pattern = 0; // 0 Dielen, 1 Fliesen
varying vec3 local;
varying vec3 world;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float v, float width) {
	float d = abs(fract(v) - 0.5);
	return smoothstep(0.5 - width, 0.5 - width * 0.4, d);
}

void fragment() {
	vec3 c = color;
	if (pattern == 1) {
		vec2 uv = abs(face.x) > 0.5 ? world.zy : (abs(face.y) > 0.5 ? world.xz : world.xy);
		c *= 1.0 - 0.35 * max(line(uv.x, 0.04), line(uv.y, 0.04));
	} else if (face.y > 0.5) {
		float plank = floor(world.x / 1.5);
		c *= 1.0 - 0.28 * max(line(world.x / 1.5, 0.03), line(world.z / 5.0 + fract(plank * 0.37), 0.008));
		c *= 0.94 + 0.12 * fract(sin(plank * 12.9) * 43.7);
	}
	if (face.y > 0.5) {
		vec2 rim = size.xz * 0.5 - abs(local.xz);
		c = mix(c, c * 1.7 + 0.03, 1.0 - smoothstep(0.04, 0.12, min(rim.x, rim.y)));
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
