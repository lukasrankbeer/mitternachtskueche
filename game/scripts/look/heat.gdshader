shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Glühende Luft: Flammenvorhang (carpet = 0) oder verkohlter Boden mit Glutadern dahinter (carpet = 1).
uniform float carpet = 0.0;
uniform float shift = 0.0;
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;

void fragment() {
	float up = 1.0 - UV.y;
	if (carpet < 0.5) {
		vec2 at = vec2(UV.x * 2.6 + shift, UV.y * 0.55 + TIME * 0.55);
		float n = texture(rauschen, at + texture(rauschen, at * 1.7 + TIME * 0.2).rg * 0.16).r;
		float fine = texture(rauschen, vec2(UV.x * 7.0 - shift, UV.y * 1.4 + TIME * 1.1)).g;
		float body = n * 1.15 + (fine - 0.5) * 0.35 - up * 0.95 + 0.12;
		float hot = clamp(body * 1.7, 0.0, 1.0);
		vec3 c = mix(vec3(0.7, 0.05, 0.01), vec3(1.0, 0.3, 0.02), smoothstep(0.05, 0.4, hot));
		c = mix(c, vec3(1.0, 0.7, 0.2), smoothstep(0.4, 0.9, hot));
		ALBEDO = c * 1.15;
		ALPHA = smoothstep(0.08, 0.28, body) * 0.86;
	} else {
		vec2 at = vec2(UV.x * 3.2, UV.y * 5.4);
		float n = texture(rauschen, at * 0.5).r;
		float veins = 1.0 - smoothstep(0.0, 0.09, abs(texture(rauschen, at * 0.42 + 0.3).g - 0.5));
		float pulse = 0.6 + 0.4 * sin(TIME * 2.6 + n * 14.0);
		float fresh = smoothstep(0.55, 0.0, UV.y);
		vec3 c = mix(vec3(0.047, 0.017, 0.013), vec3(1.0, 0.24, 0.03), clamp(veins * pulse + fresh * (0.35 + n * 0.8), 0.0, 1.0));
		ALBEDO = c;
		ALPHA = smoothstep(1.0, 0.75, UV.y) * mix(0.9, 0.72, fresh);
	}
}
