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
	if (estado.x < 0.5) {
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
