// Ein Effekt ohne Speicher: Wo jedes Teilchen ist, folgt allein aus der Zeit. Nichts wird je Bild neu angelegt oder hochgeladen.
// Zeiten in Bildern (60 je Sekunde), Wege in Metern je Bild. Werte aus efx_recipes.gd.
global uniform float effekt_zeit;
instance uniform float begin = 0.0;
instance uniform float until = 1e9;
instance uniform float seed = 0.0;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform float every = 1.0;
uniform float wait = 0.0;
uniform float cycle = 0.0; // 0: jedes Teilchen kommt nur einmal
uniform vec2 life = vec2(30.0);
uniform vec3 place_min;
uniform vec3 place_max;
uniform vec3 speed_min;
uniform vec3 speed_max;
uniform vec3 pull;
uniform vec2 size_from = vec2(0.5);
uniform vec2 size_to = vec2(0.5);
uniform vec2 form = vec2(1.0);
uniform vec4 color_from : source_color = vec4(1.0);
uniform vec4 color_to : source_color = vec4(1.0);
uniform vec2 angle;
uniform vec2 spin;
uniform vec2 fade;
uniform int pose = 0; // 0 zur Kamera, 1 flach am Boden, 2 in Flugrichtung
uniform float frames = 0.0; // so viele Bilder bleibt jedes der 64 Bilder einer Folge stehen
uniform bool is_ring = false;
uniform vec4 ring;

float dice(float id, float round_, float channel) {
	vec3 p = fract(vec3(id + 1.7, round_ + seed * 61.0 + 3.1, channel * 7.3 + seed) * vec3(0.1031, 0.1130, 0.1377));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	float id = UV2.x;
	float age = (effekt_zeit - begin) * 60.0 - wait - id * every;
	float turn_ = cycle > 0.0 ? max(floor(age / cycle), 0.0) : 0.0;
	float born = turn_ * cycle;
	float t = age - born;
	float lasts = mix(life.x, life.y, dice(id, turn_, 1.0));
	float part = clamp(t / lasts, 0.0, 1.0);
	bool shown = age >= 0.0 && t <= lasts && wait + id * every + born <= (until - begin) * 60.0;

	vec3 speed = mix(speed_min, speed_max, vec3(dice(id, turn_, 2.0), dice(id, turn_, 3.0), dice(id, turn_, 4.0)));
	vec3 at = mix(place_min, place_max, vec3(dice(id, turn_, 5.0), dice(id, turn_, 6.0), dice(id, turn_, 7.0))) + speed * t + 0.5 * pull * t * t;
	vec3 stretch = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec2 corner;
	if (is_ring) {
		corner = VERTEX.xy * mix(mix(ring.x, ring.y, part), mix(ring.z, ring.w, part), VERTEX.z);
	} else {
		corner = VERTEX.xy * form * mix(mix(size_from.x, size_from.y, dice(id, turn_, 8.0)), mix(size_to.x, size_to.y, dice(id, turn_, 9.0)), part);
		float a = radians(mix(angle.x, angle.y, dice(id, turn_, 10.0)) + mix(spin.x, spin.y, dice(id, turn_, 11.0)) * t);
		corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * corner;
	}
	if (pose == 1) {
		VERTEX = (MODELVIEW_MATRIX * vec4(at + vec3(corner.x, 0.0, -corner.y), 1.0)).xyz;
	} else {
		VERTEX = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
		vec2 up = vec2(0.0, 1.0);
		if (pose == 2) {
			vec2 way = (MODELVIEW_MATRIX * vec4(speed + pull * t, 0.0)).xy;
			up = length(way) > 1e-6 ? normalize(way) : up;
		}
		VERTEX.xy += (vec2(up.y, -up.x) * corner.x * stretch.x + up * corner.y * stretch.y) * (shown ? 1.0 : 0.0);
	}
	if (!shown) {
		VERTEX = vec3(0.0, 0.0, 10.0);
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
	COLOR = mix(color_from, color_to, part);
	COLOR.a *= (fade.x > 0.0 ? clamp(t / fade.x, 0.0, 1.0) : 1.0) * (fade.y > 0.0 ? clamp((lasts - t) / fade.y, 0.0, 1.0) : 1.0);
	if (frames > 0.0) {
		float cell = min(floor(t / frames), 63.0);
		UV = (UV + vec2(mod(cell, 8.0), floor(cell / 8.0))) / 8.0;
	}
}

void fragment() {
	vec4 seen = texture(picture, UV);
	// Die Bilder sind für kräftige Farben gemalt, darum hier noch einmal dunkler gerechnet.
	ALBEDO = pow(seen.rgb, vec3(2.2)) * COLOR.rgb;
	ALPHA = seen.a * COLOR.a;
}
