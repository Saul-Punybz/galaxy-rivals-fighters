shader_type spatial;
// Bala enemiga: núcleo casi blanco, funda del color de la facción y borde oscuro nítido para que
// se lea sobre cualquier fondo. Formas (INSTANCE_CUSTOM.x): 0 orbe · 1 grano · 2 rombo · 3 espina ·
// 4 globo · 5 lanza. Siempre encima de todo (sin prueba de profundidad).
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

varying vec4 cus;
varying vec4 col;

void vertex() {
	cus = INSTANCE_CUSTOM;
	col = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	int f = int(cus.x + 0.5);
	float d;
	if (f == 2) {
		d = abs(p.x) + abs(p.y);
	} else if (f == 3 || f == 5) {
		// espina: punta hacia el avance (UV.y = 1 adelante)
		float w = mix(1.0, 0.08, UV.y);
		d = max(abs(p.x) / max(w, 0.05), abs(p.y));
	} else {
		d = length(p);
	}
	float aa = max(fwidth(d), 0.02);
	float nucleo = 1.0 - smoothstep(0.30, 0.52, d);
	vec3 c = mix(col.rgb * 1.15, vec3(1.0, 0.98, 0.95), nucleo);
	float borde = smoothstep(0.74, 0.78, d);
	c = mix(c, col.rgb * 0.18, borde);
	float a = 1.0 - smoothstep(1.0 - aa * 1.5, 1.0, d);
	ALBEDO = c;
	ALPHA = a * col.a;
}
