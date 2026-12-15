shader_type spatial;
// Balas del jugador y fichas de puntos: suaves, aditivas y algo traslúcidas para no tapar las
// balas enemigas. Mismas formas que bala_enemiga.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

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
		float w = mix(1.0, 0.15, UV.y);
		d = max(abs(p.x) / max(w, 0.05), abs(p.y));
	} else {
		d = length(p);
	}
	float halo = exp(-d * d * 3.5);
	float nucleo = exp(-d * d * 18.0);
	vec3 c = col.rgb * halo * 0.75 + vec3(1.0, 0.95, 0.9) * nucleo * 0.5;
	ALBEDO = c * col.a * smoothstep(1.0, 0.85, d);
}
