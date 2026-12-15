shader_type spatial;
// Llama de motor en una malla propia (Propulsor._llama): UV.x da la vuelta, UV.y = 0 en la boca
// de la tobera y 1 en la punta. Una sola forma continua: caliente y opaca en la boca, se afina y
// se desvanece hacia la punta; el ruido solo fluye por dentro y deshace el último tramo, nunca
// la parte pegada a la tobera. Tres tonos: núcleo caliente, funda de la raza, borde.
// estilo: 0 Imperio (nítida, dorada) · 1 Marchitos (energía que serpentea) · 2 Brotes (savia que
// late en pulsos) · 3 neutral/cristal. capa 0 = llama · capa 1 = funda larga y tenue (estela).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

instance uniform vec4 c_nucleo = vec4(1.0, 0.95, 0.8, 1.0);
instance uniform vec4 c_funda = vec4(1.0, 0.6, 0.15, 1.0);
instance uniform vec4 c_borde = vec4(0.8, 0.2, 0.05, 1.0);
// intensidad · empuje (0 frena .. 1 normal .. 2 acelera) · estilo · semilla
instance uniform vec4 p = vec4(1.0, 1.0, 0.0, 0.0);
instance uniform float capa = 0.0;

void fragment() {
	float a = UV.y;
	float estilo = p.z;
	float t = TIME + p.w * 13.0;
	float vel = 2.5 + p.y * 1.5;
	float giro = (estilo > 0.5 && estilo < 1.5) ? sin(a * 6.0 - t * 4.0) * 0.08 : 0.0;
	float n1 = vfbm_per(vec2(UV.x * 4.0 + giro * 4.0, a * 2.5 - t * vel), 4.0);
	float n2 = vruido_per(vec2(UV.x * 8.0, a * 6.0 - t * vel * 1.6), 8.0);
	float n = n1 * 0.7 + n2 * 0.3;
	// centro de la silueta (lo que mira a la cámara) = núcleo
	float frente = abs(dot(normalize(NORMAL), normalize(VIEW)));
	// caída a lo largo: entera en la boca, se apaga en la punta
	float largo = pow(1.0 - a, 1.4);
	// solo el último tramo se deshace con el ruido; la base es continua
	float deshace = smoothstep(0.0, 0.25, (1.0 - a) - (1.0 - n) * 0.45 * smoothstep(0.35, 1.0, a));
	float k = largo * deshace;
	if (k <= 0.002) discard;
	float pulso = 1.0;
	if (estilo > 1.5 && estilo < 2.5) {
		pulso = 0.8 + 0.3 * sin(a * 8.0 - t * 8.0);   // Brotes: savia que baja en pulsos
	}
	float calor = clamp(frente * (1.2 - a) * (0.75 + 0.5 * n), 0.0, 1.0);
	vec3 c = mix(c_borde.rgb, c_funda.rgb, smoothstep(0.1, 0.55, calor));
	c = mix(c, c_nucleo.rgb * 1.4, smoothstep(0.6, 0.95, calor) * (1.0 - capa));
	// vetas que fluyen por dentro, suaves
	c *= 0.8 + 0.35 * n2;
	float borde = pow(frente, capa > 0.5 ? 1.2 : 0.6);
	ALBEDO = c * k * borde * pulso * p.x;
}
