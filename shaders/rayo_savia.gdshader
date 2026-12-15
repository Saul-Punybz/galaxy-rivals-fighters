shader_type spatial;
// Rayo de SAVIA (Brotes: Semilla y Gran Tronco). UV.x a lo ancho, UV.y a lo largo (0 en la boca).
// Materia y gas, no luz: columna de savia roja con borde carmesí oscuro y mordido, núcleo rosado,
// filamentos que la recorren y pulsos que suben. Nace fina en la boca y se abre. Mezcla con alfa
// (translúcida) y con prueba de profundidad: queda por debajo de las naves, del jefe y de su propia
// nave. estado = (encendido, intensidad, largo en px, semilla) · savia = (rango, filamentos, -, -).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

instance uniform vec4 color : source_color = vec4(1.0, 0.16, 0.12, 1.0);
instance uniform vec4 estado = vec4(1.0, 1.0, 400.0, 0.0);
instance uniform vec4 savia = vec4(0.0, 2.0, 0.0, 0.0);

void fragment() {
	float largo = max(estado.z, 20.0);
	float d = UV.y * largo;                    // px desde la boca
	float y = d / 60.0;
	float t = TIME;
	float sem = estado.w * 31.0;
	float rango = savia.x;
	// entrada: nace estrecha en la boca y se abre en ~70 px; el final se desvanece fuera del campo
	float abre = mix(0.25, 1.0, smoothstep(0.0, 70.0, d));
	// la columna se hincha y adelgaza a lo largo, como savia que empuja
	float hincha = 1.0 + 0.16 * sin(y * 0.9 - t * 4.0 + sem) + 0.08 * sin(y * 2.3 - t * 7.0 + sem * 1.7);
	float x = (UV.x * 2.0 - 1.0) / (abre * hincha);
	float entra = smoothstep(0.0, 26.0, d);
	float sale = smoothstep(1.0, 0.9, UV.y);
	// borde de savia: ruido que sube con el flujo y muerde la orilla
	float n1 = vruido(vec2(x * 2.5 + sem, y * 1.1 - t * 6.0));
	float n2 = vruido(vec2(x * 6.0 - sem, y * 2.9 - t * 11.0));
	float n = n1 * 0.65 + n2 * 0.35;
	float muerde = 0.8 + 0.3 * step(2.5, rango);          // rango 3+: corteza más irregular
	float funda_f = (1.0 - abs(x)) + (n - 0.5) * muerde;
	float cuerpo = smoothstep(0.0, 0.14, funda_f);
	float interior = smoothstep(0.2, 0.75, funda_f);
	// pulsos de savia que suben por el rayo
	float pulso = 0.5 + 0.5 * sin(y * 3.2 - t * 14.0 + sem);
	pulso = pulso * pulso;
	// filamentos que se enroscan (en rango 3+ más gruesos y trenzados, como raíces)
	float nf = savia.y;
	float grosor = 0.05 + 0.04 * step(2.5, rango);
	float fil = 0.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		if (fi >= nf) break;
		float lado = mod(fi, 2.0) < 0.5 ? 1.0 : -1.0;
		float cx = sin(y * (1.6 + 0.35 * fi) - t * (7.0 + fi) + sem + fi * 2.1) * (0.38 + 0.12 * fi / max(nf, 1.0)) * lado;
		float g = grosor * (0.7 + 0.5 * vruido(vec2(y * 2.0 + fi * 5.0, t * 2.0)));
		fil = max(fil, smoothstep(g, g * 0.25, abs(x - cx)));
	}
	float nucleo = exp(-x * x * 22.0) * (0.6 + 0.4 * pulso);
	// grumos de gas dentro de la columna (materia, no una barra lisa)
	float grumo = vfbm(vec2(x * 1.8 + sem, y * 0.8 - t * 5.0));
	vec3 oscuro = vec3(0.22, 0.01, 0.03);
	vec3 rojo = color.rgb * (0.6 + 0.45 * grumo);
	vec3 rosa = vec3(1.0, 0.5, 0.62);
	vec3 c = mix(oscuro, rojo * (0.75 + 0.25 * pulso), interior);
	c = mix(c, rosa, fil * 0.7 * interior);
	c = mix(c, rosa * 1.35, nucleo * 0.6);
	float a = cuerpo * mix(0.42, 0.7, interior) * (0.8 + 0.3 * grumo);
	a = max(a, fil * cuerpo * 0.75);
	ALBEDO = c;
	ALPHA = clamp(a * entra * sale * estado.y, 0.0, 1.0);
}
