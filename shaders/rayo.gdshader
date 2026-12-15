shader_type spatial;
// Rayo (láser) sobre un cuadro: UV.x a lo ancho, UV.y a lo largo. Núcleo blanco, funda del color
// y bordes que se deshacen. modo: 0 = aviso (línea fina tenue que late) · 1 = activo.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

instance uniform vec4 color : source_color = vec4(1.0, 0.7, 0.2, 1.0);
instance uniform vec4 estado = vec4(1.0, 1.0, 0.0, 0.0);   // modo · intensidad · tiempo · grosor de aviso

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float cola = smoothstep(0.0, 0.04, UV.y) * smoothstep(1.0, 0.97, UV.y);
	vec3 c;
	if (estado.x < 0.5) {
		float linea = 1.0 - smoothstep(0.0, 0.25, x);
		float late = 0.5 + 0.5 * sin(TIME * 22.0);
		c = color.rgb * linea * (0.35 + 0.35 * late);
	} else {
		float flujo = 0.85 + 0.15 * sin(UV.y * 60.0 - TIME * 40.0);
		float funda = exp(-x * x * 3.0);
		float nucleo = exp(-x * x * 40.0);
		c = color.rgb * funda * 0.9 * flujo + vec3(1.0, 0.97, 0.92) * nucleo * 1.1;
	}
	ALBEDO = c * cola * estado.y;
}
