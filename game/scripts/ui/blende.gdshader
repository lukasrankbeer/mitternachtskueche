shader_type canvas_item;
// Kreisblende mit weich leuchtendem Rand. open: 0 zu, 1 ganz offen.
uniform sampler2D glut : repeat_enable, filter_linear_mipmap;
uniform sampler2D reif : repeat_enable, filter_linear_mipmap;
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
uniform float open = 1.0;
uniform vec2 middle = vec2(0.5);

void fragment() {
	vec2 ratio = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 way = (UV - middle) * ratio;
	float far = length((abs(middle - 0.5) + 0.5) * ratio) + 0.1;
	float radius = open * far;
	// Links lodert der Rand wie Feuer, rechts bricht er in Zacken wie Eis.
	float angle = atan(way.y, way.x);
	float side = smoothstep(-0.08, 0.08, UV.x - 0.5);
	float n = texture(rauschen, way / max(length(way), 0.001) * 0.45 + vec2(0.0, TIME * 0.4)).r;
	float zack = abs(fract(angle * 7.0) - 0.5) + abs(fract(angle * 17.0 + 0.3) - 0.5) * 0.5;
	radius -= mix(n * 0.16, zack * 0.07, side) * smoothstep(0.0, 0.3, radius);
	float d = length(way) - radius;
	float edge = smoothstep(0.05, 0.0, abs(d - 0.004)) * step(0.001, open);
	float grain = texture(rauschen, UV * ratio * 1.6).r;
	vec3 coal = mix(vec3(0.055, 0.017, 0.014), vec3(0.15, 0.045, 0.03), grain);
	vec4 plate = texture(glut, UV * ratio * 1.3);
	coal *= 0.5 + plate.r;
	coal += vec3(0.75, 0.1, 0.012) * smoothstep(0.5, 0.15, plate.a) * smoothstep(0.25, 0.7, grain) * (0.6 + 0.3 * sin(TIME * 2.0 + UV.x * 8.0));
	vec3 ice = mix(vec3(0.012, 0.05, 0.10), vec3(0.04, 0.16, 0.27), grain);
	ice += vec3(0.28, 0.5, 0.62) * smoothstep(0.55, 1.0, texture(reif, UV * ratio * 1.1).r) * (0.35 + grain * 0.6);
	float seam = smoothstep(-0.05, 0.05, UV.x - 0.5 + (grain - 0.5) * 0.3);
	vec3 rim = mix(mix(vec3(0.9, 0.15, 0.02), vec3(1.0, 0.8, 0.3), edge), vec3(0.8, 0.96, 1.0), side);
	COLOR = vec4(mix(mix(coal, ice, seam), rim, edge * 0.9), smoothstep(-0.002, 0.002, d));
}
