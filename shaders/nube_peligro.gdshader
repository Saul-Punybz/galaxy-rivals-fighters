shader_type spatial;
// Nube de gas del escenario (peligro: tapa naves, nunca las balas). Cúmulo con forma: lóbulos
// con borde definido, interior en dos colores de la nebulosa del nivel, filo iluminado del lado
// del sol y remolino lento. Mezcla normal (opaca a medias), de frente a la cámara.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

instance uniform vec4 c_a : source_color = vec4(0.3, 0.1, 0.4, 1.0);
instance uniform vec4 c_b : source_color = vec4(0.1, 0.3, 0.5, 1.0);
instance uniform vec4 estado = vec4(0.0, 0.0, 0.0, 0.75);   // -, semilla, -, opacidad

void vertex() {
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float s = length(MODEL_MATRIX[0].xyz);
	mv = mv * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
	MODELVIEW_MATRIX = mv;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float sem = estado.y * 50.0;
	float ang = TIME * 0.05;
	vec2 q = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang))) * p;
	float w = vfbm(q * 1.5 + sem);
	float n = vfbm(q * 2.4 + w * 1.5 + sem);
	float forma = (1.0 - length(p) * 1.15) + (n - 0.5) * 1.1;
	// sin contorno: el borde se desvanece; volumen por capas más densas y oscuras adentro
	float a = smoothstep(0.0, 0.45, forma);
	float dentro = smoothstep(0.2, 0.8, forma);
	vec3 c = mix(c_a.rgb, c_b.rgb, smoothstep(0.35, 0.7, w));
	c *= 0.9 - 0.45 * dentro;
	// luz suave del lado del sol (arriba a la izquierda), sin filo
	c *= 0.85 + 0.3 * smoothstep(0.4, -0.6, p.x + p.y) * (1.0 - dentro);
	ALBEDO = c;
	ALPHA = a * estado.w * (0.55 + 0.45 * dentro);
}
