shader_type spatial;
// La misma bocanada pero aditiva (núcleo caliente de explosiones, plumas de motor, polen).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

instance uniform vec4 tinte : source_color = vec4(1.0, 0.6, 0.2, 1.0);
instance uniform vec4 estado = vec4(0.0, 0.0, 1.0, 1.0);   // edad · semilla · (sin uso) · intensidad

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float s = length(MODEL_MATRIX[0].xyz);
	mv = mv * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
	MODELVIEW_MATRIX = mv;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = ruido(p * 2.6 + estado.y * 7.0 + TIME * 0.6) * 0.6 + ruido(p * 6.0 - estado.y * 3.0) * 0.4;
	float r = length(p) + (n - 0.5) * 0.5;
	float cuerpo = exp(-r * r * 3.2);
	float vida = 1.0 - smoothstep(0.2, 1.0, estado.x);
	ALBEDO = tinte.rgb * cuerpo * vida * estado.w * smoothstep(1.0, 0.6, length(p));
}
