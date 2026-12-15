shader_type spatial;
// Halo de atmósfera alrededor del planeta de fondo (esfera un poco más grande, cara de atrás):
// brilla en el borde del lado del sol y se apaga hacia la noche.
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 c_atmos : source_color = vec3(0.4, 0.6, 1.0);
uniform vec3 al_sol = vec3(-0.7, 0.5, -0.5);
uniform float fuerza = 0.8;
varying vec3 wn;

void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float nv = clamp(dot(-NORMAL, VIEW), 0.0, 1.0);
	float halo = pow(nv, 3.0) * smoothstep(0.0, 0.35, 1.0 - nv);
	float lado = smoothstep(-0.3, 0.6, dot(normalize(wn), normalize(al_sol)));
	ALBEDO = c_atmos * halo * fuerza * (0.25 + 0.75 * lado);
}
