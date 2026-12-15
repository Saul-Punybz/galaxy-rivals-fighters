shader_type spatial;
// Rayo (láser) sobre un cuadro: UV.x a lo ancho, UV.y a lo largo (0 en la boca).
// Aviso: línea fina que late y se va engrosando (anticipación). Activo: núcleo blanco, funda del
// color con flujo interior que corre hacia adelante, borde irregular recortado por erosión y
// vetas que se retuercen. estado = (modo, intensidad, largo en px, semilla).
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

instance uniform vec4 color : source_color = vec4(1.0, 0.7, 0.2, 1.0);
instance uniform vec4 estado = vec4(1.0, 1.0, 400.0, 0.0);

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float largo = max(estado.z, 20.0);
	float y = UV.y * largo / 60.0;            // en unidades de ~60 px
	float cola = smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.96, UV.y);
	float sem = estado.w * 31.0;
	vec3 c;
	if (estado.x > 2.5) {
		// MARCHITO (Osario): rayo de gas corrosivo. Funda de gas violeta oscuro mordida por la erosión,
		// tramos espesos que corren de la boca al blanco (más seguidos con la carga), vetas de bilis y
		// un hilo claro lila que se engrosa al cargar. k = carga 0..1 (estado.x = 3 + k).
		// tramo de trenza (estado.x = 5 + k): sin puntas; estado.w = desplazamiento a lo largo
		float tramo = step(4.5, estado.x);
		float k = clamp(estado.x - 3.0 - 2.0 * tramo, 0.0, 1.0);
		y += tramo * estado.w * 31.0;
		sem *= 1.0 - tramo;
		float t = TIME;
		float n1 = vruido(vec2(x * 2.2 + sem, y * 1.1 - t * (6.0 + 6.0 * k)));
		float n2 = vruido(vec2(x * 5.5 - sem, y * 2.7 - t * (11.0 + 8.0 * k)));
		float n = n1 * 0.6 + n2 * 0.4;
		float tramos = 0.5 + 0.5 * sin(y * (1.6 + 1.4 * k) - t * (9.0 + 14.0 * k) + sem);
		float grueso = 0.78 + 0.22 * tramos;
		float boca = mix(mix(0.3, 1.0, smoothstep(0.0, 1.4, y)), 1.0, tramo);     // nace estrecho: no tapa la proa
		x /= boca;
		float funda_f = (grueso - abs(x)) + (n - 0.5) * 0.9;
		float funda = smoothstep(0.0, 0.16, funda_f);
		float interior = smoothstep(0.25, 0.7, funda_f);
		float vetas = smoothstep(0.09, 0.0, abs(x - sin(y * 1.9 - t * 8.0 + sem) * 0.42)) * 0.5
			+ smoothstep(0.07, 0.0, abs(x + sin(y * 1.5 - t * 7.0 + sem * 2.0) * 0.36)) * 0.35;
		float hilo = exp(-x * x * mix(70.0, 22.0, k));
		vec3 violeta = color.rgb;
		vec3 oscuro = vec3(0.22, 0.07, 0.36);
		vec3 lila = vec3(0.74, 0.58, 1.0);
		c = mix(oscuro, violeta * (0.75 + 0.35 * tramos), interior) * funda * (0.55 + 0.25 * k)
			+ violeta * vetas * funda * (0.5 + 0.4 * k)
			+ lila * hilo * (0.3 + 0.35 * k) * (0.8 + 0.2 * tramos);
		cola = mix(smoothstep(0.0, 0.5, y) * smoothstep(1.0, 0.9, UV.y), smoothstep(0.0, 0.6, y), tramo);
	} else if (estado.x > 1.5) {
		// SOLAR (Imperio: rayo cargado, foco y bomba). Haces finos que nacen separados en la boca, se
		// trenzan y convergen en el rayo central; filo naranja nítido, cuerpo dorado translúcido con
		// flujo que avanza, núcleo claro estrecho. Los extremos se desvanecen (nunca cortados).
		// tramo de una trenza (estado.x = 2.2): sin puntas ni apertura; estado.w = desplazamiento
		float tramo_s = step(2.1, estado.x);
		y += tramo_s * estado.w * 31.0;
		sem *= 1.0 - tramo_s;
		float t = TIME;
		float ab = (1.0 - smoothstep(0.0, 0.22, UV.y)) * (1.0 - tramo_s);            // apertura cerca de la boca
		float hilos = 0.0;
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float fase = fi * 1.5708 + sem;
			float cx = sin(y * 0.9 - t * 7.0 + fase) * (0.18 + 0.5 * ab) * (fi < 2.0 ? 1.0 : -1.0);
			hilos += smoothstep(0.07, 0.0, abs(x - cx)) * (0.55 + 0.45 * sin(y * 4.0 - t * 22.0 + fi));
		}
		float n = vruido(vec2(x * 3.0 + sem, y * 1.4 - t * 10.0));
		float cuerpo_f = 0.55 - abs(x) + (n - 0.5) * 0.12;
		float cuerpo = smoothstep(0.0, 0.05, cuerpo_f);
		float filo = smoothstep(0.0, 0.04, cuerpo_f) * smoothstep(0.12, 0.04, cuerpo_f);
		float flujo = 0.55 + 0.45 * sin(y * 5.0 - t * 26.0 + x * 2.0);
		float nucleo = exp(-x * x * 90.0);
		vec3 oro = vec3(1.0, 0.72, 0.25);
		vec3 naranja = vec3(1.0, 0.42, 0.08);
		c = oro * cuerpo * (0.32 + 0.25 * flujo) * (1.0 - ab * 0.6)
			+ naranja * filo * 0.9 * (1.0 - ab * 0.5)
			+ oro * hilos * 0.55
			+ vec3(1.0, 0.94, 0.8) * nucleo * 0.85 * (1.0 - ab * 0.7);
		cola = mix(smoothstep(0.0, 0.05, UV.y) * smoothstep(1.0, 0.82, UV.y), 1.0, tramo_s);
	} else if (estado.x < 0.5) {
		float linea = 1.0 - smoothstep(0.0, 0.3, abs(x));
		float late = 0.5 + 0.5 * sin(TIME * 22.0);
		float viaja = 0.6 + 0.4 * sin(y * 3.0 - TIME * 18.0);
		c = color.rgb * linea * (0.35 + 0.35 * late) * viaja;
	} else {
		float t = TIME;
		float n1 = vruido(vec2(x * 2.0 + sem, y * 1.2 - t * 9.0));
		float n2 = vruido(vec2(x * 5.0 - sem, y * 3.1 - t * 16.0));
		float n = n1 * 0.6 + n2 * 0.4;
		// borde irregular: la erosión muerde la funda
		float funda_f = (1.0 - abs(x)) + (n - 0.5) * 0.7;
		float funda = smoothstep(0.0, 0.12, funda_f);
		float interior = smoothstep(0.25, 0.65, funda_f);
		float flujo = 0.7 + 0.3 * sin(y * 6.0 - t * 30.0 + x * 3.0);
		float vetas = smoothstep(0.08, 0.0, abs(x - sin(y * 2.2 - t * 12.0 + sem) * 0.45)) * 0.6
			+ smoothstep(0.06, 0.0, abs(x + sin(y * 1.7 - t * 10.0 + sem * 2.0) * 0.4)) * 0.4;
		float nucleo = exp(-x * x * 30.0);
		vec3 borde = color.rgb * 0.55;
		c = mix(borde, color.rgb * 1.1 * flujo, interior) * funda + color.rgb * vetas * funda * 0.8
			+ vec3(1.0, 0.97, 0.92) * nucleo * (1.0 + 0.2 * sin(y * 9.0 - t * 40.0));
	}
	ALBEDO = c * cola * estado.y;
}
