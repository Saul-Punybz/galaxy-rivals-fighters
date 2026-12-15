shader_type spatial;
// Bocanada de gas que mira a la cámara: explosiones, humo, estelas de motor y nubes de corrosión.
// Ruido propio (sin texturas). instance: color · (edad 0..1, semilla, calor 0..1, opacidad)
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

instance uniform vec4 tinte : source_color = vec4(0.4, 0.4, 0.45, 1.0);
instance uniform vec4 calor_color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
instance uniform vec4 estado = vec4(0.0, 0.0, 0.0, 1.0);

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
	float edad = estado.x;
	float n = ruido(p * 2.3 + estado.y * 9.0 + vec2(0.0, edad * 1.5)) * 0.6 + ruido(p * 5.1 - estado.y * 4.0) * 0.4;
	float r = length(p) + (n - 0.5) * 0.55;
	float cuerpo = smoothstep(0.95, 0.25, r);
	float calor = estado.z * smoothstep(0.65, 0.0, r) * (1.0 - edad);
	vec3 c = mix(tinte.rgb, calor_color.rgb * 1.6, clamp(calor, 0.0, 1.0));
	float a = cuerpo * (1.0 - smoothstep(0.35, 1.0, edad)) * estado.w;
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * smoothstep(1.0, 0.75, length(p));
}
