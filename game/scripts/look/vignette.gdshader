shader_type canvas_item;
// Dunkle Ecken lenken den Blick auf die Figuren.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	COLOR = vec4(0.102, 0.037, 0.027, smoothstep(0.75, 1.65, length(p * vec2(0.95, 1.0))) * 0.75);
}
