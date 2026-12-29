shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Spur auf dem Boden: nasse Tapser oder Ruß. Löst sich entlang der Maske auf.
uniform sampler2D maske : filter_linear_mipmap;
uniform sampler2D rauschen : repeat_enable;
uniform vec4 color : source_color = vec4(0.5, 0.8, 1.0, 0.4);
instance uniform float age = 1.0;

void fragment() {
	float shape = texture(maske, UV).a;
	float gone = texture(rauschen, UV * 0.4).r;
	ALBEDO = color.rgb;
	ROUGHNESS = 0.08;
	ALPHA = shape * color.a * smoothstep(age * 1.3 - 0.35, age * 1.3 - 0.05, gone + 0.25) * smoothstep(1.0, 0.7, age);
}
