shader_type spatial;
// Capa de gas del fondo (paralaje): nebulosa en dos o tres colores con bordes definidos y
// vetas oscuras, aditiva y tenue. Cada capa baja a su propia velocidad.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

uniform vec3 c_a : source_color = vec3(0.3, 0.1, 0.4);
uniform vec3 c_b : source_color = vec3(0.1, 0.3, 0.5);
uniform vec3 c_c : source_color = vec3(0.6, 0.3, 0.2);
uniform float fuerza = 0.25;
uniform float desp = 0.0;
uniform float escala = 2.0;
uniform float semilla = 0.0;
uniform float aspecto = 1.0;

void fragment() {
	vec2 q = vec2(UV.x * aspecto, UV.y - desp) * escala + semilla;
	float w = vfbm(q * 0.7 + TIME * 0.004);
	float n = vfbm(q + w * 1.8);
	float m = vfbm(q * 2.3 - w);
	float cuerpo = smoothstep(0.42, 0.62, n);
	float vetas = smoothstep(0.05, 0.0, abs(m - 0.5)) * cuerpo;
	vec3 c = mix(c_a, c_b, smoothstep(0.3, 0.7, w));
	c = mix(c, c_c, smoothstep(0.55, 0.8, m) * 0.8);
	float borde = UV.x * (1.0 - UV.x) * UV.y * (1.0 - UV.y) * 16.0;
	ALBEDO = (c * cuerpo + c * vetas * 0.6) * fuerza * clamp(borde, 0.0, 1.0);
}
