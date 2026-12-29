shader_type canvas_item;
// Kreisblende mit weich leuchtendem Rand. open: 0 zu, 1 ganz offen.
uniform float open = 1.0;
uniform vec2 middle = vec2(0.5);

void fragment() {
	vec2 ratio = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 way = (UV - middle) * ratio;
	float far = length((abs(middle - 0.5) + 0.5) * ratio) + 0.1;
	float radius = open * far;
	// Der Rand wabert wie eine Flamme
	float angle = atan(way.y, way.x);
	radius += sin(angle * 9.0 + TIME * 5.0) * 0.008 * smoothstep(0.0, 0.3, radius);
	float d = length(way) - radius;
	float edge = smoothstep(0.012, 0.0, abs(d - 0.004)) * step(0.001, open);
	vec3 night = mix(vec3(0.075, 0.05, 0.14), vec3(0.115, 0.08, 0.205), smoothstep(1.0, 0.0, length(UV - 0.5) * 1.4));
	COLOR = vec4(mix(night, vec3(1.0, 0.843, 0.416), edge * 0.8), smoothstep(-0.002, 0.002, d));
}
