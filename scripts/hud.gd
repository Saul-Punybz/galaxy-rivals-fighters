class_name Hud
extends Control
## HUD moderno y mínimo, superpuesto al juego (sin cajas):
##   puntos arriba (grandes, finos, con conteo que rueda) · vidas y capas de escudo como iconos
##   pequeños arriba · las 4 mejoras como píldoras con su nivel abajo · la BOMBA como anillo que se
##   llena y brilla · el injerto como icono de su color · multiplicador y cadena junto a la nave solo
##   cuando cambian · barra fina del jefe arriba con su nombre · viñeta suave · F3 = FPS y balas.
## Con varios jugadores cada uno ocupa su esquina (J1 izquierda, J2 derecha, J3 al centro).

var juego
var _vis: Array = []              # por jugador: puntos que ruedan, pulsos, multiplicador, cadena
var _vineta: GradientTexture2D
var _franja: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.55))
	g.add_point(0.62, Color(0, 0, 0, 0))
	_vineta = GradientTexture2D.new()
	_vineta.gradient = g
	_vineta.fill = GradientTexture2D.FILL_RADIAL
	_vineta.fill_from = Vector2(0.5, 0.5)
	_vineta.fill_to = Vector2(1.05, 1.05)
	_vineta.width = 256
	_vineta.height = 256
	var g2 := Gradient.new()
	g2.set_color(0, Color(0, 0, 0, 0.55))
	g2.set_color(1, Color(0, 0, 0, 0))
	_franja = GradientTexture2D.new()
	_franja.gradient = g2
	_franja.fill_from = Vector2(0.5, 0.0)
	_franja.fill_to = Vector2(0.5, 1.0)
	_franja.width = 8
	_franja.height = 64


func maquetar() -> void:
	queue_redraw()


func actualizar() -> void:
	var dt := get_process_delta_time()
	while _vis.size() < juego.jugadores.size():
		_vis.append({"puntos": 0.0, "pulso": {}, "mejoras": {}, "mult": 1.0, "mult_t": 0.0, "cadena": 0, "cadena_t": 0.0, "vidas": -1, "vidas_t": 0.0})
	for i in juego.jugadores.size():
		var p: Jugador = juego.jugadores[i]
		var v: Dictionary = _vis[i]
		v["puntos"] = lerpf(float(v["puntos"]), float(p.puntos), clampf(dt * 8.0, 0.0, 1.0))
		if absf(float(v["puntos"]) - p.puntos) < 1.0:
			v["puntos"] = float(p.puntos)
		for t in Jugador.MEJORAS:
			if int(v["mejoras"].get(t, 0)) != int(p.mejoras[t]):
				v["pulso"][t] = 0.6
				v["mejoras"][t] = int(p.mejoras[t])
		for t in v["pulso"].keys():
			v["pulso"][t] = maxf(0.0, float(v["pulso"][t]) - dt)
		if absf(p.mult - float(v["mult"])) >= 0.1:
			v["mult"] = p.mult
			v["mult_t"] = 1.3
		v["mult_t"] = maxf(0.0, float(v["mult_t"]) - dt)
		if p.cadena >= 5 and p.cadena != int(v["cadena"]):
			v["cadena"] = p.cadena
			v["cadena_t"] = 1.2
		v["cadena_t"] = maxf(0.0, float(v["cadena_t"]) - dt)
		if int(v["vidas"]) != p.vidas:
			v["vidas"] = p.vidas
			v["vidas_t"] = 0.6
		v["vidas_t"] = maxf(0.0, float(v["vidas_t"]) - dt)
	queue_redraw()


func _draw() -> void:
	if juego == null:
		return
	var campo: Rect2 = juego.rect_campo()
	draw_texture_rect(_vineta, campo, false)
	var n: int = juego.jugadores.size()
	for i in n:
		if i < _vis.size():
			_jugador(juego.jugadores[i], _vis[i], i, n, campo)
	var j: Enemigo = juego.jefe_actual if juego.jefe_actual != null else juego.jefe_inter
	if j != null and j.muriendo < 0.0:
		_barra_jefe(j, campo)
	if juego.estado == "aviso":
		_aviso(campo)
	if juego.estado in ["final", "fin_campaña"]:
		var f: float = juego.final_t
		var a := clampf((f - 6.5) / 2.0, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, a))
		if f > 8.0:
			var b := clampf((f - 8.0) / 1.0, 0.0, 1.0)
			draw_string(Estilo.fino(), Vector2(0, size.y * 0.5 + 50), "FIN", HORIZONTAL_ALIGNMENT_CENTER, size.x, 160, Color(Estilo.TINTA, b))
	if juego.stats:
		var txt := "FPS %d   BALAS %d   MAX %d   EF %d" % [Engine.get_frames_per_second(), juego.balas_en_pantalla(), juego.balas.max_simultaneas, juego.efectos.cuantos()]
		draw_string(Estilo.mono(), campo.position + Vector2(16, campo.size.y - 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Estilo.TINTA, 0.7))


func _a_pantalla(p: Vector2, campo: Rect2) -> Vector2:
	return campo.position + Vector2(p.x / GR.ANCHO, p.y / GR.ALTO) * campo.size


func _jugador(p: Jugador, v: Dictionary, i: int, n: int, campo: Rect2) -> void:
	var c := p.color()
	var k := clampf(campo.size.y / 900.0, 0.6, 1.6)
	var m := 28.0 * k
	# esquina: J1 izquierda, J2 derecha, J3 centro
	var izq := i != 1
	var cx := campo.position.x + m if izq else campo.end.x - m
	if i == 2:
		cx = campo.position.x + campo.size.x * 0.5 - 170.0 * k
	var fino := Estilo.fino()
	var alfa := 0.25 if not p.vivo else 0.92
	# puntos: grandes y finos; con un jugador, arriba al centro
	var txt := _miles(int(v["puntos"]))
	var tam := int(34 * k)
	if n == 1:
		# en la esquina: el centro de arriba es de los enemigos y del jefe
		draw_string(fino, Vector2(cx, campo.position.y + m + tam * 0.8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(Estilo.TINTA, alfa * 0.9))
	else:
		var al := HORIZONTAL_ALIGNMENT_LEFT if izq else HORIZONTAL_ALIGNMENT_RIGHT
		var x0 := cx if izq else cx - 420.0 * k
		draw_string(fino, Vector2(x0, campo.position.y + m + tam * 0.8), txt, al, 420.0 * k, tam, Color(c.lerp(Estilo.TINTA, 0.6), alfa))
	# vidas (rombos pequeños) y capas de escudo (aros), arriba en la esquina
	var y := campo.position.y + m + tam + 6.0 * k
	var paso := 22.0 * k
	var pul := 1.0 + float(v["vidas_t"]) * 0.8
	for l in p.vidas:
		var o := Vector2(cx + (l * paso if izq else -l * paso), y + 8.0 * k)
		_rombo(o, 7.0 * k * (pul if l == p.vidas - 1 else 1.0), Color(c, alfa))
	var ec: Color = Jugador.ESCUDO_COLOR[p.raza]
	var capas := p.escudo + p.savia_escudo
	for l in capas:
		var d := (p.vidas + 0.6 + l) * paso
		var o2 := Vector2(cx + (d if izq else -d), y + 8.0 * k)
		draw_arc(o2, 7.0 * k, 0, TAU, 18, Color(ec, alfa), 2.0 * k, true)
	if not p.vivo:
		return
	# abajo: anillo de BOMBA + 4 píldoras de mejoras + injerto
	var yb := campo.end.y - m - 30.0 * k
	var anillo := Vector2(cx + (30.0 * k if izq else -30.0 * k), yb)
	var lleno := p.furia >= 100.0
	var rr := 26.0 * k
	draw_arc(anillo, rr, 0, TAU, 40, Color(1, 1, 1, 0.12), 5.0 * k, true)
	var frac := clampf(p.furia / 100.0, 0.0, 1.0)
	var onda := sin(Time.get_ticks_msec() * 0.008)
	draw_arc(anillo, rr, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, Color(c, 0.75 + 0.25 * onda if lleno else 0.8), 5.0 * k, true)
	if lleno:
		draw_circle(anillo, rr * 0.55, Color(c, 0.35 + 0.25 * onda))
		draw_arc(anillo, rr + 6.0 * k, 0, TAU, 40, Color(c, 0.25), 2.0 * k, true)
	else:
		draw_circle(anillo, rr * 0.3, Color(c, 0.25))
	# píldoras de mejoras
	var pw := 64.0 * k
	var ph := 16.0 * k
	for mi in 4:
		var tipo: String = Jugador.MEJORAS[mi]
		var mc: Color = Jugador.MEJORA_COLOR[tipo]
		var nv := int(p.mejoras[tipo])
		var px := anillo.x + rr + 18.0 * k + mi * (pw + 10.0 * k)
		if not izq:
			px = anillo.x - rr - 18.0 * k - (mi + 1) * pw - mi * 10.0 * k
		var r := Rect2(px, yb - ph * 0.5, pw, ph)
		var pulso := float(v["pulso"].get(tipo, 0.0))
		if pulso > 0.0:
			r = r.grow(pulso * 6.0 * k)
		_pildora(r, Color(1, 1, 1, 0.1))
		if nv > 0:
			_pildora(Rect2(r.position, Vector2(r.size.x * nv / 4.0, r.size.y)), Color(mc, 0.85))
		_icono(tipo, Vector2(r.position.x + r.size.x * 0.5, r.position.y - 13.0 * k), 6.0 * k, Color(mc, 0.9))
	# injerto
	if p.injerto != "":
		var ic: Color = Jugador.INJERTO_COLOR[p.injerto]
		var io := Vector2(anillo.x, yb - rr - 30.0 * k)
		_rombo(io, 11.0 * k, Color(ic, 0.9))
		for l in p.injerto_nivel:
			draw_circle(io + Vector2((l - (p.injerto_nivel - 1) * 0.5) * 9.0 * k, 18.0 * k), 2.5 * k, ic)
	# multiplicador y cadena junto a la nave, solo cuando cambian
	var sp := _a_pantalla(p.pos, campo)
	if float(v["mult_t"]) > 0.0 and p.mult > 1.05:
		var a := clampf(float(v["mult_t"]) / 0.4, 0.0, 1.0)
		draw_string(fino, sp + Vector2(34.0 * k, -30.0 * k - (1.3 - float(v["mult_t"])) * 16.0), "x%.1f" % p.mult, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), Color(c.lerp(Color.WHITE, 0.5), a))
	if float(v["cadena_t"]) > 0.0:
		var a2 := clampf(float(v["cadena_t"]) / 0.4, 0.0, 1.0)
		draw_string(Estilo.titulo(), sp + Vector2(-90.0 * k, -40.0 * k - (1.2 - float(v["cadena_t"])) * 20.0), str(p.cadena), HORIZONTAL_ALIGNMENT_RIGHT, 56.0 * k, int(30 * k), Color(c, a2))


func _miles(x: int) -> String:
	var s := str(x)
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = " " + out
	return out


func _pildora(r: Rect2, c: Color) -> void:
	var h := r.size.y * 0.5
	if r.size.x <= r.size.y:
		draw_circle(r.position + Vector2(h, h), h, c)
		return
	draw_rect(Rect2(r.position.x + h, r.position.y, r.size.x - r.size.y, r.size.y), c)
	draw_circle(r.position + Vector2(h, h), h, c)
	draw_circle(Vector2(r.end.x - h, r.position.y + h), h, c)


func _rombo(o: Vector2, s: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([o + Vector2(0, -s), o + Vector2(s * 0.75, 0), o + Vector2(0, s), o + Vector2(-s * 0.75, 0)]), c)


func _icono(tipo: String, o: Vector2, s: float, c: Color) -> void:
	match tipo:
		"arma":
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, -s), o + Vector2(s * 0.8, s), o + Vector2(-s * 0.8, s)]), c)
		"apoyo":
			for k in 3:
				draw_circle(o + Vector2.from_angle(-PI * 0.5 + TAU * k / 3.0) * s * 0.65, s * 0.4, c)
		"escudo":
			draw_arc(o, s * 0.8, 0, TAU, 20, c, 2.0, true)
		_:
			draw_circle(o, s * 0.85, c)


func _barra_jefe(j: Enemigo, campo: Rect2) -> void:
	var k := clampf(campo.size.y / 900.0, 0.6, 1.6)
	# barra fina pegada al borde de arriba; nombre a su izquierda y tiempo a su derecha, en la
	# misma línea: el jefe queda debajo, sin nada encima
	var w := campo.size.x * 0.4
	var x := campo.position.x + (campo.size.x - w) * 0.5
	var y := campo.position.y + 24.0 * k
	# franja oscura suave detrás: el nombre se lee aunque haya efectos debajo
	draw_texture_rect(_franja, Rect2(campo.position.x + campo.size.x * 0.12, campo.position.y, campo.size.x * 0.76, 52.0 * k), false)
	var c: Color = GR.COLOR.get(j.fac, GR.COLOR["imperio"])[0]
	var fs := int(18 * k)
	draw_string(Estilo.titulo(), Vector2(x - 14.0 * k - 300.0 * k, y + fs * 0.35), j.nombre, HORIZONTAL_ALIGNMENT_RIGHT, 300.0 * k, fs, Color(Estilo.TINTA, 0.9))
	if j.invul < 50.0:
		var resto := maxf(0.0, j.tiempo_fase() - j.fase_t)
		draw_string(Estilo.fino(), Vector2(x + w + 14.0 * k, y + fs * 0.35), "%.0f" % resto, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Estilo.TINTA, 0.7))
	# segmentos finos, uno por fase, proporcionales a su vida
	var total := 0.0
	for f in j.fases:
		total += float(f["hp"])
	var acum := 0.0
	for i in j.fases.size():
		var fw := w * float(j.fases[i]["hp"]) / maxf(total, 1.0)
		var seg := Rect2(x + acum, y, fw - 4.0, 4.0 * k)
		draw_rect(seg, Color(1, 1, 1, 0.12))
		var q := 0.0
		if i > j.fase:
			q = 1.0
		elif i == j.fase:
			q = clampf(j.fase_hp / maxf(j.fase_hpmax, 1.0), 0.0, 1.0)
		draw_rect(Rect2(seg.position, Vector2(seg.size.x * q, seg.size.y)), c if i == j.fase else Color(c, 0.45))
		acum += fw


func _aviso(campo: Rect2) -> void:
	var y := campo.position.y + campo.size.y * 0.42
	var a := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.015)
	var nombre: String = Catalogo.jefe(juego.nivel["jefe"]["clave"], juego.nivel["jefe"]["fac"]).get("nombre", "")
	draw_rect(Rect2(campo.position.x, y, campo.size.x, 90), Color(0.5, 0.04, 0.02, 0.32 * a))
	draw_rect(Rect2(campo.position.x, y, campo.size.x, 2), Color(1, 0.35, 0.15, a))
	draw_rect(Rect2(campo.position.x, y + 88, campo.size.x, 2), Color(1, 0.35, 0.15, a))
	draw_string(Estilo.fino(), Vector2(campo.position.x, y + 62), nombre, HORIZONTAL_ALIGNMENT_CENTER, campo.size.x, 56, Color(Estilo.TINTA, a))
