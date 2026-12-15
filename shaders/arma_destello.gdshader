shader_type spatial;
// Destello de arma: un cuadro que mira a la cámara. Sirve de fogonazo en la boca, luz que se
// junta al cargar, chispa de impacto, cabeza de proyectil y bola de fuego (con ruido propio).
// Un solo material compartido; todo lo que cambia va en uniformes de instancia. Sin texturas.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform vec4 c_core = vec4(1.0, 1.0, 1.0, 1.0);   // colores ya en lineal
instance uniform vec4 c_mid = vec4(1.0, 0.6, 0.2, 1.0);
instance uniform vec4 c_edge = vec4(1.0, 0.3, 0.05, 1.0);
// brillo · tamaño del núcleo · radio del anillo corto (0 = sin anillo) · estrella 0..1
instance uniform vec4 anim = vec4(1.0, 1.0, 0.0, 0.0);
// carga 0..1 (luz que converge) · semilla · fuego (1 = bola de fuego) · enfriado 0..1
instance uniform vec4 extra = vec4(0.0, 0.0, 0.0, 0.0);

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x),
			mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	mv = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = mv;
	MODELVIEW_NORMAL_MATRIX = mat3(mv);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec3 col = vec3(0.0);
	if (extra.z > 0.5) {
		// bola de fuego: borde roto por ruido, blanca al centro, se enfría a rojo oscuro
		float frio = extra.w;
		float n = ruido(p * 2.6 + extra.y * 7.0) * 0.65 + ruido(p * 5.7 - extra.y * 3.0 + TIME * 0.7) * 0.35;
		float rr = r + (n - 0.5) * 0.6;
		float cuerpo = smoothstep(0.8, 0.22, rr);
		float calor = clamp(cuerpo * (1.3 - frio * 1.25) + (0.45 - rr) * 0.7 * (1.0 - frio), 0.0, 1.0);
		vec3 c = mix(c_edge.rgb, c_mid.rgb, smoothstep(0.12, 0.5, calor));
		c = mix(c, c_core.rgb * 1.8, smoothstep(0.55, 0.95, calor));
		col = c * cuerpo;
	} else {
		float nuc = max(anim.y, 0.05);
		float centro = exp(-r * r * 30.0 / (nuc * nuc));
		float halo = exp(-r * r * 6.0);
		col = c_core.rgb * centro * 2.2 + c_mid.rgb * halo * 0.85 + c_edge.rgb * exp(-r * r * 2.4) * 0.22;
		if (anim.w > 0.0) {
			// estrella: un trazo ancho horizontal y uno corto vertical
			float sx = exp(-abs(p.y) * 30.0) * exp(-p.x * p.x * 3.2);
			float sy = exp(-abs(p.x) * 30.0) * exp(-p.y * p.y * 9.0);
			col += (c_core.rgb * 0.7 + c_mid.rgb) * (sx + sy * 0.6) * anim.w;
		}
		if (anim.z > 0.0) {
			float g = (r - anim.z) / 0.05;
			col += (c_mid.rgb + c_edge.rgb * 0.5) * exp(-g * g) * 0.8;
		}
		if (extra.x > 0.0) {
			// carga: rayos de luz que viajan hacia el centro
			float a = atan(p.y, p.x);
			float rayos = pow(max(0.0, sin(a * 5.0 + extra.y + sin(a * 3.0 + TIME * 1.3) * 0.8)), 6.0);
			float viaje = fract(r * 2.4 + TIME * 2.8 + sin(a * 2.0 + extra.y) * 0.5);
			float banda = smoothstep(0.0, 0.35, viaje) * smoothstep(1.0, 0.55, viaje);
			col += (c_mid.rgb + c_core.rgb * 0.4) * rayos * banda * smoothstep(1.0, 0.3, r) * smoothstep(0.04, 0.25, r) * extra.x * 1.5;
		}
	}
	ALBEDO = col * anim.x * smoothstep(1.0, 0.82, r);
	ALPHA = 1.0;
}
