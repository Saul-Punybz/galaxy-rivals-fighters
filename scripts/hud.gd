class_name Hud
extends Control
## HUD brutalista dibujado a mano: paneles por jugador (nave, puntos, vidas, potencia, furia,
## multiplicador, injerto), barra del jefe segmentada por fase con su nombre y cronómetro, franja de
## aviso y contador de FPS/balas (F3). Apaisado: paneles a los lados. Vertical: franjas arriba/abajo.

var juego
var _rects: Array = []           # rect de cada panel de jugador


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func maquetar() -> void:
	var campo: Rect2 = juego.rect_campo()
	_rects.clear()
	var n: int = juego.jugadores.size() if not juego.jugadores.is_empty() else (juego.config.get("naves", []) as Array).size()
	var tam: Vector2 = juego.size
	var vertical := tam.y > tam.x
	if vertical:
		var alto := maxf(60.0, campo.position.y - 8.0)
		for i in n:
			var w := tam.x / maxf(n, 1)
			_rects.append(Rect2(i * w + 4, 4, w - 8, alto))
	else:
		var ancho_lado := campo.position.x - 24.0
		var w2 := clampf(ancho_lado, 160.0, 400.0)
		var izq_x := campo.position.x - 12.0 - w2
		var der_x := campo.end.x + 12.0
		var h := minf(330.0, (tam.y - 36.0) * 0.5)
		var sitios := [Rect2(izq_x, 12, w2, h), Rect2(der_x, 12, w2, h), Rect2(izq_x, 24 + h, w2, h)]
		for i in n:
			_rects.append(sitios[i])
	queue_redraw()


func actualizar() -> void:
	queue_redraw()


func _draw() -> void:
	if juego == null:
		return
	var campo: Rect2 = juego.rect_campo()
	# marco del campo
	draw_rect(campo.grow(3), Color(Estilo.TINTA, 0.25), false, 3.0)
	for i in juego.jugadores.size():
		if i < _rects.size():
			_panel(juego.jugadores[i], _rects[i])
	# barra del jefe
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
			draw_string(Estilo.titulo(), Vector2(0, size.y * 0.5 + 60), "FIN", HORIZONTAL_ALIGNMENT_CENTER, size.x, 180, Color(Estilo.TINTA, b))
	if juego.stats:
		var txt := "FPS %d   BALAS %d   MAX %d   EF %d" % [Engine.get_frames_per_second(), juego.balas_en_pantalla(), juego.balas.max_simultaneas, juego.efectos.cuantos()]
		draw_rect(Rect2(campo.position + Vector2(0, campo.size.y - 30), Vector2(campo.size.x, 30)), Color(0, 0, 0, 0.7))
		draw_string(Estilo.mono(), campo.position + Vector2(10, campo.size.y - 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Estilo.TINTA)


func _panel(p: Jugador, r: Rect2) -> void:
	var c := p.color()
	draw_rect(r, Estilo.VIDRIO)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), c)
	draw_rect(r, Color(Estilo.TINTA, 0.14), false, 2.0)
	var x := r.position.x + 16
	var y := r.position.y + 14
	var fh := clampf(r.size.x / 9.0, 18.0, 40.0)
	var tit := Estilo.titulo()
	var mono := Estilo.mono()
	draw_string(tit, Vector2(x, y + fh), "J%d  %s" % [p.idx + 1, Jugador.NOMBRES[p.nave]], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, int(fh), c)
	y += fh + 10
	draw_string(mono, Vector2(x, y + fh * 0.9), "%09d" % p.puntos, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, int(fh * 0.9), Estilo.TINTA)
	y += fh + 6
	if r.size.y < 120:
		return
	var fs := int(clampf(fh * 0.5, 12, 18))
	# vidas
	draw_string(tit, Vector2(x, y + fs), "VIDAS", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Estilo.TENUE)
	for k in Jugador.VIDAS:
		var on := k < p.vidas
		draw_rect(Rect2(x + 90 + k * 26, y + 2, 20, fs), c if on else Color(1, 1, 1, 0.08))
	if p.escudo > 0 or p.savia_escudo > 0:
		draw_rect(Rect2(x + 90 + Jugador.VIDAS * 26 + 10, y + 2, 20, fs), Color(0.6, 0.9, 1.0) if p.escudo > 0 else Color(1.0, 0.5, 0.65), false, 3.0)
	y += fs + 12
	# potencia
	draw_string(tit, Vector2(x, y + fs), "POTENCIA", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Estilo.TENUE)
	for k in 5:
		draw_rect(Rect2(x + 90 + k * 26, y + 2, 20, fs), Estilo.TINTA if k < p.potencia else Color(1, 1, 1, 0.08))
	y += fs + 12
	# furia
	var llena := p.furia >= 100.0
	draw_string(tit, Vector2(x, y + fs), "FURIA", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c if llena else Estilo.TENUE)
	var bw := r.size.x - 32 - 90
	draw_rect(Rect2(x + 90, y + 2, bw, fs), Color(1, 1, 1, 0.08))
	var parpadeo := 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.012) if llena else 1.0
	draw_rect(Rect2(x + 90, y + 2, bw * p.furia / 100.0, fs), Color(c, parpadeo))
	y += fs + 12
	# multiplicador
	draw_string(tit, Vector2(x, y + fs), "ROCE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Estilo.TENUE)
	draw_string(mono, Vector2(x + 90, y + fs), "x%.2f" % p.mult, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Estilo.TINTA)
	y += fs + 12
	# injerto
	if p.injerto != "":
		var ic: Color = Jugador.INJERTO_COLOR[p.injerto]
		draw_rect(Rect2(x, y, r.size.x - 32, fs + 10), Color(ic, 0.22))
		draw_rect(Rect2(x, y, 6, fs + 10), ic)
		draw_string(tit, Vector2(x + 14, y + fs + 2), "%s  %s" % [Jugador.INJERTO_NOMBRE[p.injerto], "I".repeat(p.injerto_nivel)], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 50, fs, Estilo.TINTA)
	if not p.vivo:
		draw_rect(r, Color(0, 0, 0, 0.6))
		draw_string(tit, r.position + Vector2(16, r.size.y * 0.5 + 10), "FUERA", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Estilo.TENUE)


func _barra_jefe(j: Enemigo, campo: Rect2) -> void:
	var x := campo.position.x + 10
	var y := campo.position.y + 10
	var w := campo.size.x - 20
	var c: Color = GR.COLOR.get(j.fac, GR.COLOR["imperio"])[0]
	draw_rect(Rect2(x, y, w, 40), Color(0, 0, 0, 0.55))
	draw_string(Estilo.titulo(), Vector2(x + 8, y + 22), j.nombre, HORIZONTAL_ALIGNMENT_LEFT, w * 0.6, 22, Estilo.TINTA)
	if j.invul < 50.0:
		var resto := maxf(0.0, j.tiempo_fase() - j.fase_t)
		draw_string(Estilo.mono(), Vector2(x + w - 70, y + 22), "%05.1f" % resto, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Estilo.TINTA)
	# segmentos: uno por fase, proporcionales a su vida
	var total := 0.0
	for f in j.fases:
		total += float(f["hp"])
	var bx := x + 8
	var bw := w - 16
	var acum := 0.0
	for i in j.fases.size():
		var fw := bw * float(j.fases[i]["hp"]) / maxf(total, 1.0)
		var seg := Rect2(bx + acum, y + 28, fw - 3, 8)
		draw_rect(seg, Color(1, 1, 1, 0.1))
		var k := 0.0
		if i > j.fase:
			k = 1.0
		elif i == j.fase:
			k = clampf(j.fase_hp / maxf(j.fase_hpmax, 1.0), 0.0, 1.0)
		draw_rect(Rect2(seg.position, Vector2(seg.size.x * k, seg.size.y)), c if i == j.fase else Color(c, 0.55))
		acum += fw


func _aviso(campo: Rect2) -> void:
	var y := campo.position.y + campo.size.y * 0.42
	var a := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.015)
	var nombre: String = Catalogo.jefe(juego.nivel["jefe"]["clave"], juego.nivel["jefe"]["fac"]).get("nombre", "")
	draw_rect(Rect2(campo.position.x, y, campo.size.x, 70), Color(0.6, 0.05, 0.02, 0.55 * a))
	draw_rect(Rect2(campo.position.x, y, campo.size.x, 4), Color(1, 0.3, 0.1, a))
	draw_rect(Rect2(campo.position.x, y + 66, campo.size.x, 4), Color(1, 0.3, 0.1, a))
	draw_string(Estilo.titulo(), Vector2(campo.position.x, y + 50), nombre, HORIZONTAL_ALIGNMENT_CENTER, campo.size.x, 46, Color(Estilo.TINTA, a))
