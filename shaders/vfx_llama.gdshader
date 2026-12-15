shader_type spatial;
// Llama estilizada en una malla abierta (cono o cilindro): UV.x da la vuelta, UV.y = 0 en la
// tobera y 1 en la punta. Capas de ruido que fluyen a distinta velocidad, borde definido por
// erosión (no mancha borrosa), tres tonos: núcleo caliente, funda de la raza, borde que se deshace.
// estilo: 0 Imperio (nítida, dorada) · 1 Marchitos (energía que gotea y serpentea) · 2 Brotes
// (savia que late en pulsos) · 3 neutral/cristal. Todo por instancia: un material compartido.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

instance uniform vec4 c_nucleo = vec4(1.0, 0.95, 0.8, 1.0);
instance uniform vec4 c_funda = vec4(1.0, 0.6, 0.15, 1.0);
instance uniform vec4 c_borde = vec4(0.8, 0.2, 0.05, 1.0);
// intensidad · empuje (0 frena .. 1 normal .. 2 acelera) · estilo · semilla
instance uniform vec4 p = vec4(1.0, 1.0, 0.0, 0.0);

void fragment() {
	float a = UV.y;                                   // 0 tobera .. 1 punta
	float estilo = p.z;
	float t = TIME + p.w * 13.0;
	float vel = 2.2 + p.y * 1.6;
	float giro = (estilo > 0.5 && estilo < 1.5) ? sin(a * 7.0 - t * 5.0) * 0.12 : 0.0;
	vec2 q = vec2(UV.x * 6.0 + giro * 6.0, a * 3.0 - t * vel);
	float n1 = vfbm_per(q, 6.0);
	float n2 = vruido_per(vec2(UV.x * 12.0, a * 7.0 - t * vel * 1.7), 12.0);
	float n = n1 * 0.65 + n2 * 0.35;
	// forma: gruesa en la tobera, se adelgaza hacia la punta; la erosión la recorta
	float cuerpo = 1.0 - a;
	if (estilo > 1.5 && estilo < 2.5) {
		// Brotes: pulsos de savia que bajan por la llama
		cuerpo *= 0.75 + 0.35 * sin(a * 9.0 - t * 9.0);
	}
	float umbral = a * 0.95 + 0.05;
	float m = cuerpo * 1.25 + (n - 0.5) * 0.9 - umbral * 0.55;
	float aa = 0.06;
	float forma = smoothstep(0.0, aa, m);
	if (forma <= 0.001) discard;
	// volumen: la cara que mira a la cámara es más caliente
	float frente = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float calor = clamp(m * 1.3 * frente * (1.0 - a * 0.7), 0.0, 1.0);
	vec3 c = mix(c_borde.rgb * 0.8, c_funda.rgb, smoothstep(0.08, 0.45, calor));
	c = mix(c, c_nucleo.rgb * 1.3, smoothstep(0.72, 1.0, calor));
	// vetas que fluyen dentro de la llama
	c *= 0.65 + 0.6 * smoothstep(0.35, 0.75, n2);
	// el borde de la erosión brilla un poco (línea definida)
	float linea = smoothstep(aa * 2.5, aa, m) * forma;
	c += c_funda.rgb * linea * 0.8;
	if (estilo > 0.5 && estilo < 1.5) {
		// Marchitos: gotas que se desprenden en la punta
		float gota = smoothstep(0.62, 0.7, vruido_per(vec2(UV.x * 5.0, a * 4.0 - t * 1.2), 5.0)) * smoothstep(0.4, 0.9, a);
		c += c_funda.rgb * gota * 0.6;
	}
	ALBEDO = c * forma * p.x * 0.8 * smoothstep(0.0, 0.08, a + 0.02);
}
