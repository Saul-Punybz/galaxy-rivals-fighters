shader_type spatial;
// Escudo de cristal / savia: solo el borde (fresnel) se enciende, el centro queda limpio.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.5, 0.85, 1.0, 1.0);
uniform float fuerza = 0.9;

void fragment() {
	float borde = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float late = 0.8 + 0.2 * sin(TIME * 4.0);
	ALBEDO = color.rgb * borde * fuerza * late;
}
