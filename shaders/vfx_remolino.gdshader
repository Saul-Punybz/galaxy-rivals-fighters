shader_type spatial;
// Remolino de la bomba en un disco plano sobre el campo: brazos en espiral recortados por
// erosión, tres tonos y giro. p = (progreso 0..1, brazos, torsión, intensidad).
// Anticipación (se enrosca hacia dentro) → golpe (se abre de golpe) → disipación (se deshace).
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

instance uniform vec4 c1 = vec4(1.0, 0.95, 0.85, 1.0);
instance uniform vec4 c2 = vec4(1.0, 0.6, 0.15, 1.0);
instance uniform vec4 c3 = vec4(0.7, 0.2, 0.05, 1.0);
instance uniform vec4 p = vec4(0.0, 5.0, 4.0, 1.0);

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float prog = p.x;
	float abre = smoothstep(0.0, 0.35, prog);               // radio que alcanza
	float muere = smoothstep(0.55, 1.0, prog);              // se deshace
	float giro = TIME * 2.5 + prog * 6.0;
	float brazo = sin(a * p.y + log(max(r, 0.02)) * p.z * (1.0 - prog * 0.5) - giro);
	float n = vfbm(vec2(a * 2.0, r * 4.0 - TIME * 1.5)) ;
	float forma = (brazo * 0.5 + 0.5) + (n - 0.5) * 0.9 - muere * 1.1;
	float frente = smoothstep(abre * 1.02, abre * 0.85, r);   // borde de avance
	float cuerpo = smoothstep(0.35, 0.45, forma) * frente * smoothstep(0.0, 0.08, r);
	float calor = smoothstep(0.55, 0.95, forma) * (1.0 - r) * (1.0 - muere);
	vec3 c = mix(c3.rgb, c2.rgb, smoothstep(0.35, 0.6, forma));
	c = mix(c, c1.rgb * 1.5, calor);
	// filo encendido en el frente
	float filo = smoothstep(0.05, 0.0, abs(r - abre * 0.94)) * (1.0 - muere) * smoothstep(0.3, 0.6, forma);
	c += c2.rgb * filo * 1.2;
	ALBEDO = c * max(cuerpo, filo) * p.w * smoothstep(1.0, 0.95, r);
}
