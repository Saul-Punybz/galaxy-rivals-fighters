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
var _borde_rojo: GradientTexture2D
var _alfa := 1.0                  # el HUD de abajo se vuelve casi transparente si la nave está debajo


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
	var g3 := Gradient.new()
	g3.set_color(0, Color(1, 1, 1, 0))
	g3.set_color(1, Color(1, 1, 1, 1))
	g3.add_point(0.7, Color(1, 1, 1, 0))
	_borde_rojo = GradientTexture2D.new()
	_borde_rojo.gradient = g3
	_borde_rojo.fill = GradientTexture2D.FILL_RADIAL
	_borde_rojo.fill_from = Vector2(0.5, 0.5)
	_borde_rojo.fill_to = Vector2(1.1, 1.1)
	_borde_rojo.width = 256
	_borde_rojo.height = 256


func maquetar() -> void:
	queue_redraw()


func actualizar() -> void:
	var dt := get_process_delta_time()
	while _vis.size() < juego.jugadores.size():
		_vis.append({"puntos": 0.0, "pulso": {}, "mejoras": {}, "mult": 1.0, "mult_t": 0.0, "cadena": 0, "cadena_t": 0.0, "vidas": -1, "vidas_t": 0.0,
			"figura": {}, "rango": 0, "rango_t": 0.0})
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
		if int(v["rango"]) != p.rango:
			v["rango_t"] = 0.8 if p.rango > int(v["rango"]) else 0.0
			v["rango"] = p.rango
		v["rango_t"] = maxf(0.0, float(v["rango_t"]) - dt)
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
	# peligro: borde de pantalla rojo suave que late si alguien tiene el casco bajo
	var peligro := false
	for p in juego.jugadores:
		if p.vivo and p.casco_frac() < Jugador.PELIGRO:
			peligro = true
	if peligro:
		var lat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_texture_rect(_borde_rojo, campo, false, Color(0.9, 0.08, 0.04, 0.22 + 0.16 * lat))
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
	if not p.vivo:
		return
	# abajo: anillo de BOMBA + 4 píldoras de mejoras + injerto
	var yb := campo.end.y - m - 30.0 * k
	var zona := Rect2(cx - 20.0 * k if izq else cx - 400.0 * k, yb - 110.0 * k, 420.0 * k, 160.0 * k)
	_alfa = 1.0
	for o in juego.jugadores:
		if o.vivo and zona.grow(30.0 * k).has_point(_a_pantalla(o.pos, campo)):
			_alfa = 0.18
	var anillo := Vector2(cx + (30.0 * k if izq else -30.0 * k), yb)
	var lleno := p.furia >= 100.0
	var rr := 26.0 * k
	draw_arc(anillo, rr, 0, TAU, 40, _ca(Color(1, 1, 1, 0.12)), 5.0 * k, true)
	var frac := clampf(p.furia / 100.0, 0.0, 1.0)
	var onda := sin(Time.get_ticks_msec() * 0.008)
	draw_arc(anillo, rr, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, _ca(Color(c, 0.75 + 0.25 * onda if lleno else 0.8)), 5.0 * k, true)
	if lleno:
		draw_circle(anillo, rr * 0.55, _ca(Color(c, 0.35 + 0.25 * onda)))
		draw_arc(anillo, rr + 6.0 * k, 0, TAU, 40, _ca(Color(c, 0.25)), 2.0 * k, true)
	else:
		draw_circle(anillo, rr * 0.3, _ca(Color(c, 0.25)))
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
		# la figura de la vuelta: apagada (solo contorno) hasta recogerla en esta vuelta; encendida,
		# más grande, llena y con un halo de su color
		var fo := Vector2(r.position.x + r.size.x * 0.5, r.position.y - 15.0 * k)
		var tomada := p.colores.has(tipo)
		var vf := float(v["figura"].get(tipo, 0.0))
		vf = move_toward(vf, 1.0 if tomada else 0.0, get_process_delta_time() * 5.0)
		v["figura"][tipo] = vf
		if vf > 0.01:
			draw_circle(fo, 13.0 * k * (1.0 + 0.4 * pulso), _ca(Color(mc, 0.16 * vf)))
		_figura(tipo, fo, (6.0 + 2.5 * vf) * k, Color(mc, lerpf(0.4, 1.0, vf)), vf > 0.5)
	# RANGO: 4 barras que crecen (como la señal), a la derecha de las figuras, encendidas en el
	# color de la raza; la que se acaba de ganar late un momento
	var gx := anillo.x + rr + 18.0 * k + 4.0 * (pw + 10.0 * k) + 4.0 * k
	if not izq:
		gx = anillo.x - rr - 18.0 * k - 4.0 * (pw + 10.0 * k) - 4.0 * k - 4.0 * 7.0 * k
	var rp := float(v.get("rango_t", 0.0))
	for g in Jugador.RANGO_MAX:
		var on := g < p.rango
		var gc := Color(c.lerp(Color.WHITE, 0.2), 0.95) if on else Color(1, 1, 1, 0.13)
		var gh := (7.0 + 4.0 * g) * k * (1.0 + (rp * 0.5 if on and g == p.rango - 1 else 0.0))
		var gb := yb + ph * 0.5
		draw_rect(Rect2(gx + g * 7.0 * k, gb - gh, 4.0 * k, gh), _ca(gc))
	_barra_casco(p, v, izq, Vector2(cx, yb - rr - 26.0 * k), k)
	# injerto
	if p.injerto != "":
		var ic: Color = Jugador.INJERTO_COLOR[p.injerto]
		var io := Vector2(anillo.x, yb - rr - 74.0 * k)
		_rombo(io, 11.0 * k, Color(ic, 0.9))
		for l in p.injerto_nivel:
			draw_circle(io + Vector2((l - (p.injerto_nivel - 1) * 0.5) * 9.0 * k, 18.0 * k), 2.5 * k, ic)
	_alfa = 1.0
	# multiplicador y cadena junto a la nave, solo cuando cambian
	var sp := _a_pantalla(p.pos, campo)
	# arco fino de casco pegado a la nave: aparece al recibir daño y se queda por debajo del 35 %
	var fr := p.casco_frac()
	var vis_arco := clampf(1.6 - p.golpe_t, 0.0, 1.0) if fr >= 0.35 else 1.0
	if vis_arco > 0.0:
		var ra := 46.0 * k
		var a0 := PI * 0.62
		var span := PI * 0.76
		draw_arc(sp, ra, a0, a0 + span, 24, Color(1, 1, 1, 0.15 * vis_arco), 3.0 * k, true)
		var cc := _color_casco(p, c)
		draw_arc(sp, ra, a0 + span * (1.0 - fr), a0 + span, 24, Color(cc, 0.85 * vis_arco), 3.0 * k, true)
	if float(v["mult_t"]) > 0.0 and p.mult > 1.05:
		var a := clampf(float(v["mult_t"]) / 0.4, 0.0, 1.0)
		draw_string(fino, sp + Vector2(34.0 * k, -30.0 * k - (1.3 - float(v["mult_t"])) * 16.0), "x%.1f" % p.mult, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), Color(c.lerp(Color.WHITE, 0.5), a))
	if float(v["cadena_t"]) > 0.0:
		var a2 := clampf(float(v["cadena_t"]) / 0.4, 0.0, 1.0)
		draw_string(Estilo.titulo(), sp + Vector2(-90.0 * k, -40.0 * k - (1.2 - float(v["cadena_t"])) * 20.0), str(p.cadena), HORIZONTAL_ALIGNMENT_RIGHT, 56.0 * k, int(30 * k), Color(c, a2))


func _color_casco(p: Jugador, c: Color) -> Color:
	var fr := p.casco_frac()
	if fr < Jugador.PELIGRO:
		var lat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		return Color(1.0, 0.15 + 0.15 * lat, 0.08).lerp(Color(1, 0.6, 0.5), lat * 0.4)
	return c.lerp(Color.WHITE, 0.15)


## Barra de CASCO grande y clara (abajo, sobre las mejoras): casco en el color de la raza, el
## trozo perdido se vacía con retardo, la capa de ESCUDO encima en su color, y las cargas de
## ESQUIVA a su lado.
func _barra_casco(p: Jugador, _v: Dictionary, izq: bool, o: Vector2, k: float) -> void:
	var w := 300.0 * k
	var h := 14.0 * k
	var x := o.x if izq else o.x - w
	var r := Rect2(x, o.y - h * 0.5, w, h)
	var c := p.color()
	_pildora(r, Color(1, 1, 1, 0.1))
	var fr := p.casco_frac()
	var fv := clampf(p.casco_vis / p.casco_max, 0.0, 1.0)
	if fv > fr:
		_pildora(_tramo(r, fv, izq), Color(1.0, 0.85, 0.75, 0.7))
	if fr > 0.0:
		_pildora(_tramo(r, fr, izq), _color_casco(p, c))
	# marcas cada 25 puntos
	var n := int(p.casco_max / 25.0)
	for i in range(1, n):
		var mx := r.position.x + r.size.x * float(i) / n
		draw_line(Vector2(mx, r.position.y + 2), Vector2(mx, r.end.y - 2), _ca(Color(0, 0, 0, 0.35)), 1.0)
	# capa de ESCUDO (cada carga es un segmento encima de la barra)
	var ec: Color = Jugador.ESCUDO_COLOR[p.raza]
	# (los segmentos son las cargas reales: escudo + savia, tope 3; el siguiente se llena tenue
	# mientras se recarga)
	var capas := p.cargas()
	var maxe := clampi(p.escudo_max() + (1 if p.raza == "brotes" else 0), 1, Jugador.ESCUDO_TOPE)
	maxe = maxi(maxe, capas)
	var sw := (w - 6.0 * k * (maxe - 1)) / maxe
	for i in maxe:
		var sx := r.position.x + i * (sw + 6.0 * k) if izq else r.end.x - (i + 1) * sw - i * 6.0 * k
		var seg := Rect2(sx, r.position.y - 9.0 * k, sw, 5.0 * k)
		if i < capas:
			_pildora(seg, Color(ec, 0.95))
		elif i == capas:
			_pildora(seg, Color(1, 1, 1, 0.07))
			var rec := p.recarga_escudo()
			if rec > 0.0 and p.escudo_t > 0.0:
				_pildora(_tramo(seg, clampf(p.escudo_t / rec, 0.0, 1.0), izq), Color(ec, 0.35))
		else:
			_pildora(seg, Color(1, 1, 1, 0.07))
	# cargas de ESQUIVA
	for i in Jugador.ESQUIVA_CARGAS:
		var q := Vector2(r.end.x + 16.0 * k + i * 16.0 * k, o.y) if izq else Vector2(r.position.x - 16.0 * k - i * 16.0 * k, o.y)
		var lista := p.esquiva_cargas > i
		if lista:
			_rombo(q, 7.0 * k, Color(c.lerp(Color.WHITE, 0.3), 0.95))
		else:
			var fc := clampf(p.esquiva_recarga, 0.0, 1.0) if i == p.esquiva_cargas else 0.0
			_rombo(q, 7.0 * k, Color(1, 1, 1, 0.12))
			if fc > 0.2:
				_rombo(q, 7.0 * k * fc, Color(c, 0.6))


func _tramo(r: Rect2, f: float, izq: bool) -> Rect2:
	var w := maxf(r.size.y, r.size.x * f)
	return Rect2(r.position.x if izq else r.end.x - w, r.position.y, w, r.size.y)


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


func _ca(c: Color) -> Color:
	return Color(c, c.a * _alfa)


func _pildora(r: Rect2, c0: Color) -> void:
	var c := _ca(c0)
	var h := r.size.y * 0.5
	if r.size.x <= r.size.y:
		draw_circle(r.position + Vector2(h, h), h, c)
		return
	draw_rect(Rect2(r.position.x + h, r.position.y, r.size.x - r.size.y, r.size.y), c)
	draw_circle(r.position + Vector2(h, h), h, c)
	draw_circle(Vector2(r.end.x - h, r.position.y + h), h, c)


func _rombo(o: Vector2, s: float, c0: Color) -> void:
	var c := _ca(c0)
	draw_colored_polygon(PackedVector2Array([o + Vector2(0, -s), o + Vector2(s * 0.75, 0), o + Vector2(0, s), o + Vector2(-s * 0.75, 0)]), c)


## Figura de la vuelta: llena si se recogió, solo el contorno si falta
func _figura(tipo: String, o: Vector2, s: float, c0: Color, lleno: bool) -> void:
	if lleno:
		_icono(tipo, o, s, c0)
		return
	var c := _ca(c0)
	var w := maxf(1.2, s * 0.22)
	match tipo:
		"arma":
			var pts := PackedVector2Array([o + Vector2(0, -s), o + Vector2(s * 0.8, s), o + Vector2(-s * 0.8, s), o + Vector2(0, -s)])
			draw_polyline(pts, c, w, true)
		"apoyo":
			for k in 3:
				draw_arc(o + Vector2.from_angle(-PI * 0.5 + TAU * k / 3.0) * s * 0.65, s * 0.36, 0, TAU, 12, c, w * 0.8, true)
		"escudo":
			draw_arc(o, s * 0.8, 0, TAU, 20, c, w * 0.7, true)
		_:
			draw_arc(o, s * 0.8, 0, TAU, 20, c, w, true)


func _icono(tipo: String, o: Vector2, s: float, c0: Color) -> void:
	var c := _ca(c0)
	match tipo:
		"arma":
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, -s), o + Vector2(s * 0.8, s), o + Vector2(-s * 0.8, s)]), c)
		"apoyo":
			for k in 3:
				draw_circle(o + Vector2.from_angle(-PI * 0.5 + TAU * k / 3.0) * s * 0.65, s * 0.4, c)
		"escudo":
			draw_arc(o, s * 0.75, 0, TAU, 20, c, maxf(2.0, s * 0.32), true)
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
