extends Node
## Raíz: lee los argumentos, arma las pantallas (portada, selección, carga, juego, pausa,
## continuar, resultados, final, récords, opciones, niveles) y lleva el flujo de la campaña.
##
## Argumentos (después de --):
##   --prueba                       batería de pruebas sin ventana (sale con código != 0 si falla)
##   --auto                         un bot juega solo; imprime nivel, puntos, balas máximas y errores
##   --nave=X / --raza=X            nave del jugador 1 (o la ligera de esa raza)
##   --naves=a,b,c                  naves de cada jugador · --jugadores=N
##   --dificultad=asistido|normal|duro · --nivel=1..12 · --hasta=N · --jefe · --final
##   --invencible · --rapido · --sin-intro · --stats · --rango=0..4 (rango del arma al empezar)
##   --quieto=X                     vitrinas: la nave fija en esa fracción del ancho
##   --captura=S1,S2,...            guarda PNG en capturas/ a esos segundos de juego y sale

const VERSION := "prueba-1"

var args := {}
var capa: CanvasLayer
var pantalla: Control
var juego: Juego
var overlay: Control
var cfg_partida: Dictionary = {}
var continues := 2
var _rapido := false
var _capturas: Array = []
var _vacio_total := 0.0
var _muertes_antes := 0
var _medias: Array = []
var _t_juego := 0.0
var _auto := false
var _fin_auto := false
var _t_real := 0.0
var _final_t := -1.0
var _pausa_bloqueo := 0.0


func _ready() -> void:
	_leer_args()
	Datos.cargar_opciones()
	Entrada.preparar_acciones()
	get_tree().root.theme = Estilo.tema()
	capa = CanvasLayer.new()
	add_child(capa)
	if args.has("auto") or args.has("captura") or args.has("vitrina-armas") or args.has("vitrina-titan"):
		Datos.solo_lectura = true
	if args.has("prueba"):
		var p := Pruebas.new()
		var fallas: int = await p.correr(self)
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit(1 if fallas > 0 else 0)
		return
	if Datos.pantalla_completa and not args.has("captura") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_rapido = args.has("rapido")
	if args.has("captura"):
		for s in String(args["captura"]).split(","):
			_capturas.append(float(s))
	if args.has("auto") or args.has("nivel") or args.has("final") or args.has("jefe") or args.has("nave") or args.has("raza") \
			or args.has("vitrina-armas") or args.has("vitrina-titan"):
		_auto = args.has("auto")
		_empezar_directo()
		if String(args.get("pantalla", "")) == "pausa":
			# solo para capturas: pausa sola a los 6 s, guarda la imagen y sale
			await get_tree().create_timer(6.0).timeout
			pausa()
			await get_tree().create_timer(0.5).timeout
			await _guardar_captura("pausa")
			get_tree().quit()
	elif args.has("pantalla"):
		# solo para capturas: abre una pantalla directo
		match String(args["pantalla"]):
			"faccion", "nave", "seleccion":
				seleccion(1)
				var sel: Elegir = pantalla.get_child(pantalla.get_child_count() - 1)
				await get_tree().process_frame
				sel.sel[0] = 0
				sel._refrescar()
				sel.accion("derecha")
				if String(args["pantalla"]) != "faccion":
					sel.accion("aceptar")
					sel.accion("derecha")
			"cooperativo":
				cooperativo(1)
				var sc: Seleccion = pantalla.get_child(pantalla.get_child_count() - 1)
				await get_tree().process_frame
				sc._entrar("teclado")
				sc._entrar("pad:7")
				sc.slots[1]["raza"] = 1
				sc.slots[1]["nave"] = 1
				sc._refrescar()
			"records":
				records()
			"opciones":
				opciones(portada)
			"niveles":
				niveles()
			_:
				portada()
	else:
		portada()


func _exit_tree() -> void:
	Modelos.liberar()


func _leer_args() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var i := s.find("=")
		if i >= 0:
			args[s.substr(0, i)] = s.substr(i + 1)
		else:
			args[s] = true


func _naves_args() -> Array:
	var n := int(args.get("jugadores", 1))
	var naves: Array = []
	if args.has("naves"):
		naves = Array(String(args["naves"]).split(","))
	else:
		var primera := "heraldo"
		if args.has("nave"):
			primera = String(args["nave"])
		elif args.has("raza"):
			primera = Jugador.POR_RAZA.get(String(args["raza"]), ["heraldo"])[0]
		naves.append(primera)
		var resto := ["carronero", "semilla", "heraldo", "osario", "tronco", "catedral"]
		while naves.size() < n:
			naves.append(resto[naves.size() % resto.size()])
	return naves.slice(0, clampi(maxi(n, naves.size()), 1, 3))


func _empezar_directo() -> void:
	var naves := _naves_args()
	var disps: Array = ["teclado"]
	for i in range(1, naves.size()):
		disps.append("pad:%d" % (i - 1))
	cfg_partida = {"naves": naves, "disps": disps, "dificultad": String(args.get("dificultad", "normal")),
		"nivel": int(args.get("nivel", 1)), "invencible": args.has("invencible"), "jefe": args.has("jefe"),
		# para probar: mejora ESCUDO (--escudo=N), figuras ya tomadas (--figuras=arma,apoyo), juntar
		# las que faltan en el segundo S (--completar=S) y golpes al jugador 1 (--golpes=S1,S2)
		"escudo_n": int(args.get("escudo", 0)), "figuras": String(args.get("figuras", "")),
		"completar_t": float(args.get("completar", -1.0)), "golpes_t": String(args.get("golpes", ""))}
	if args.has("rango"):
		cfg_partida["rango"] = int(args["rango"])         # rango del arma de salida (0..4), para capturas
	# vitrinas para revisar efectos de cerca (con --captura)
	if args.has("vitrina-armas"):
		cfg_partida["vitrina"] = "armas"
	elif args.has("vitrina-titan"):
		cfg_partida["vitrina"] = "titan"
		cfg_partida["vitrina_fac"] = String(args["vitrina-titan"])
	if cfg_partida.has("vitrina"):
		cfg_partida["invencible"] = true
		cfg_partida["arma"] = int(args.get("arma", 0))
		cfg_partida["apoyo"] = int(args.get("apoyo", 0))
		cfg_partida["fase"] = int(args.get("fase", 0))
		cfg_partida["bomba_t"] = float(args.get("bomba", -1.0))
		cfg_partida["foco"] = args.has("foco")
		cfg_partida["fuego"] = not args.has("sin-fuego")
		cfg_partida["casco"] = float(args.get("casco", 100.0))
		cfg_partida["esquivar"] = args.has("esquivar")
		cfg_partida["ciclo_carga"] = args.has("ciclo-carga")
		cfg_partida["barrer"] = args.has("barrer")
	continues = 2
	_iniciar_juego()
	if args.has("final"):
		juego.iniciar_final()


# ================================================================ pantallas

func _limpiar() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null
	if pantalla != null and is_instance_valid(pantalla):
		pantalla.queue_free()
	pantalla = null


func _nueva_pantalla(con_fondo := true) -> Control:
	_limpiar()
	pantalla = Control.new()
	pantalla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(pantalla)
	# transición: la pantalla nueva entra fundiéndose
	pantalla.modulate.a = 0.0
	create_tween().tween_property(pantalla, "modulate:a", 1.0, 0.3)
	if con_fondo:
		var f := FondoMenu.new()
		f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pantalla.add_child(f)
	return pantalla


func _menu(padre: Control, opciones: Array, pos := Vector2(0.08, 0.5)) -> VBoxContainer:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	caja.anchor_left = pos.x
	caja.anchor_top = pos.y
	caja.anchor_right = pos.x
	caja.anchor_bottom = pos.y
	padre.add_child(caja)
	var primero: Button = null
	for o in opciones:
		var b := Estilo.boton(o[0], 40)
		b.pressed.connect(o[1])
		caja.add_child(b)
		if primero == null:
			primero = b
	if primero != null:
		primero.call_deferred("grab_focus")
	return caja


func portada() -> void:
	Sfx.musica(0)
	var p := _nueva_pantalla()
	var t1 := Estilo.etiqueta("GALAXY RIVALS:", 120)
	t1.anchor_left = 0.08
	t1.anchor_top = 0.1
	p.add_child(t1)
	var t2 := Estilo.etiqueta("FIGHTERS", 64, Estilo.NARANJA)
	t2.anchor_left = 0.08
	t2.anchor_top = 0.1
	t2.position = Vector2(6, 118)
	p.add_child(t2)
	var ops: Array = [["JUGAR", func() -> void: seleccion(1)], ["COOPERATIVO", func() -> void: cooperativo(1)]]
	var alc := 1
	for d in ["asistido", "normal", "duro"]:
		alc = maxi(alc, Datos.nivel_alcanzado(d))
	if alc > 1:
		ops.append(["CONTINUAR", func() -> void: seleccion(-1)])
		ops.append(["NIVELES", niveles])
	ops.append(["RÉCORDS", records])
	ops.append(["OPCIONES", func() -> void: opciones(portada)])
	if not OS.has_feature("web"):               # en el navegador se cierra la pestaña
		ops.append(["SALIR", func() -> void: get_tree().quit()])
	_menu(p, ops, Vector2(0.08, 0.42))


func niveles() -> void:
	var p := _nueva_pantalla()
	var t := Estilo.etiqueta("NIVELES", 72)
	t.anchor_left = 0.08
	t.anchor_top = 0.08
	p.add_child(t)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.anchor_left = 0.08
	grid.anchor_top = 0.28
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	p.add_child(grid)
	var alc := 1
	for d in ["asistido", "normal", "duro"]:
		alc = maxi(alc, Datos.nivel_alcanzado(d))
	var primero: Button = null
	for n in Niveles.TOTAL:
		var b := Estilo.boton("%02d" % (n + 1), 44, Estilo.NARANJA, 80)
		b.custom_minimum_size = Vector2(130, 80)
		b.disabled = n + 1 > alc
		var nn := n + 1
		b.pressed.connect(func() -> void: seleccion(nn))
		grid.add_child(b)
		if primero == null:
			primero = b
	var volver := Estilo.boton("VOLVER", 32)
	volver.pressed.connect(portada)
	grid.add_child(volver)
	primero.call_deferred("grab_focus")


func records() -> void:
	var p := _nueva_pantalla()
	var t := Estilo.etiqueta("RÉCORDS", 72)
	t.anchor_left = 0.08
	t.anchor_top = 0.08
	p.add_child(t)
	var caja := VBoxContainer.new()
	caja.anchor_left = 0.08
	caja.anchor_top = 0.24
	p.add_child(caja)
	var lista := Datos.records()
	for i in 10:
		var txt := "%2d  ---------" % (i + 1)
		if i < lista.size():
			var e: Dictionary = lista[i]
			txt = "%2d  %09d  %-12s %-10s %-9s N%02d" % [i + 1, int(e["puntos"]), Jugador.NOMBRES.get(e.get("nave", ""), "?"),
				GR.NOMBRE_RAZA.get(e.get("raza", ""), ""), String(e.get("dificultad", "")).to_upper(), int(e.get("nivel", 1))]
		caja.add_child(Estilo.etiqueta(txt, 26, Estilo.TINTA if i < lista.size() else Estilo.TENUE, Estilo.mono()))
	var b := Estilo.boton("VOLVER", 36)
	b.pressed.connect(portada)
	caja.add_child(b)
	b.call_deferred("grab_focus")


func opciones(volver: Callable) -> void:
	var p: Control
	if juego != null and is_instance_valid(juego):
		_cerrar_overlay()
		p = _overlay()
	else:
		p = _nueva_pantalla()
	var t := Estilo.etiqueta("OPCIONES", 72)
	t.anchor_left = 0.08
	t.anchor_top = 0.08
	p.add_child(t)
	var caja := VBoxContainer.new()
	caja.anchor_left = 0.08
	caja.anchor_top = 0.26
	caja.add_theme_constant_override("separation", 14)
	p.add_child(caja)
	var fila := func(nombre: String, valor: float, cambio: Callable) -> HSlider:
		var h := HBoxContainer.new()
		var l := Estilo.etiqueta(nombre, 34)
		l.custom_minimum_size.x = 260
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 1
		s.step = 0.05
		s.value = valor
		s.custom_minimum_size = Vector2(360, 48)
		s.value_changed.connect(cambio)
		h.add_child(s)
		caja.add_child(h)
		return s
	var s1: HSlider = fila.call("EFECTOS", Datos.vol_efectos, func(v: float) -> void:
		Datos.vol_efectos = v
		Sfx.volumen_efectos = v)
	fila.call("MÚSICA", Datos.vol_musica, func(v: float) -> void:
		Datos.vol_musica = v
		Sfx.volumen_musica = v
		Sfx.ajustar_musica())
	var bc := Estilo.boton("PANTALLA COMPLETA  " + ("SÍ" if Datos.pantalla_completa else "NO"), 34)
	bc.pressed.connect(func() -> void:
		_conmutar_pantalla()
		bc.text = "PANTALLA COMPLETA  " + ("SÍ" if Datos.pantalla_completa else "NO"))
	caja.add_child(bc)
	var nombres := ["BAJA", "MEDIA", "ALTA"]
	var bq := Estilo.boton("CALIDAD  " + nombres[Datos.calidad], 34)
	bq.pressed.connect(func() -> void:
		Datos.calidad = (Datos.calidad + 1) % 3
		bq.text = "CALIDAD  " + nombres[Datos.calidad])
	caja.add_child(bq)
	var bv := Estilo.boton("VOLVER", 34)
	bv.pressed.connect(func() -> void:
		Datos.guardar_opciones()
		volver.call())
	caja.add_child(bv)
	s1.call_deferred("grab_focus")


func _conmutar_pantalla() -> void:
	Datos.pantalla_completa = not Datos.pantalla_completa
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Datos.pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED)
	Datos.guardar_opciones()


# ---------------------------------------------------------------- selección

## Un jugador: FACCIÓN → NAVE → DIFICULTAD
func seleccion(nivel: int) -> void:
	var p := _nueva_pantalla()
	var s := Elegir.new()
	s.nivel = nivel
	p.add_child(s)
	s.listo.connect(func(naves: Array, disps: Array, dif: String) -> void:
		var n := nivel
		if n < 0:
			n = Datos.nivel_alcanzado(dif)
		cfg_partida = {"naves": naves, "disps": disps, "dificultad": dif, "nivel": n, "invencible": args.has("invencible")}
		continues = 2
		_iniciar_juego())
	s.volver.connect(portada)


## Cooperativo de 1 a 3 jugadores (cada mando entra con disparo)
func cooperativo(nivel: int) -> void:
	var p := _nueva_pantalla()
	var s := Seleccion.new()
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.nivel = nivel
	p.add_child(s)
	s.listo.connect(func(naves: Array, disps: Array, dif: String) -> void:
		var n := nivel
		if n < 0:
			n = Datos.nivel_alcanzado(dif)
		cfg_partida = {"naves": naves, "disps": disps, "dificultad": dif, "nivel": n, "invencible": args.has("invencible")}
		continues = 2
		_iniciar_juego())
	s.volver.connect(portada)


# ---------------------------------------------------------------- juego

func _iniciar_juego() -> void:
	var nivel := int(cfg_partida.get("nivel", 1))
	_pantalla_carga(nivel, func() -> void:
		_limpiar()
		if juego != null and is_instance_valid(juego):
			juego.queue_free()
		juego = Juego.new()
		juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		capa.add_child(juego)
		if _auto:
			juego.bot = Bot.new()
			# sin --invencible el bot juega como un jugador medio (retardo e imprecisión)
			if not args.has("invencible"):
				juego.bot.habil = float(args.get("habil", 0.5))
		juego.manual = _rapido or _auto
		if DisplayServer.get_name() == "headless":
			juego.dibujar = false
		juego.stats = args.has("stats")
		juego.iniciar(cfg_partida)
		juego.nivel_terminado.connect(_nivel_terminado)
		juego.sin_vidas.connect(_sin_vidas)
		juego.pausa_pedida.connect(pausa)
		juego.final_terminado.connect(_final_terminado)
		_pausa_bloqueo = 0.5)


func _pantalla_carga(nivel: int, luego: Callable) -> void:
	if _auto and DisplayServer.get_name() == "headless":
		luego.call()
		return
	var p := _nueva_pantalla(false)
	var fondo := ColorRect.new()
	fondo.color = Estilo.NEGRO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(fondo)
	var raza_j1: String = Jugador.NAVES[cfg_partida["naves"][0]]["raza"]
	var d := Niveles.nivel(nivel, raza_j1)
	var t := Estilo.etiqueta("NIVEL %02d" % nivel, 110)
	t.anchor_left = 0.08
	t.anchor_top = 0.36
	p.add_child(t)
	var fac: String = d["fac"]
	var nom: String = GR.NOMBRE_RAZA.get(fac, "CUSTODIOS" if fac == "custodios" else "CRISTAL")
	var t2 := Estilo.etiqueta(nom, 48, (GR.COLOR.get(fac, GR.COLOR["imperio"])[0] as Color))
	t2.anchor_left = 0.08
	t2.anchor_top = 0.36
	t2.position.y = 112
	p.add_child(t2)
	await get_tree().process_frame
	await get_tree().process_frame
	Modelos.precargar(Niveles.modelos(d))
	for n in cfg_partida["naves"]:
		Modelos.precargar([n])
	Sfx.pista(nivel)
	await get_tree().create_timer(0.6).timeout
	luego.call()


func _process(delta: float) -> void:
	_t_real += delta
	_pausa_bloqueo = maxf(0.0, _pausa_bloqueo - delta)
	if juego != null and is_instance_valid(juego) and juego.manual and not juego.pausado:
		var pasos := 1
		if _rapido:
			pasos = 40 if DisplayServer.get_name() == "headless" else 3
		else:
			pasos = 1
		for k in pasos:
			if juego.estado in ["terminado", "perdida", "fin_campaña"]:
				break
			juego.paso(GR.PASO)
			_t_juego += GR.PASO
		if not _rapido and _auto:
			pass
	elif juego != null and is_instance_valid(juego) and not juego.pausado:
		_t_juego += delta
	elif juego == null:
		_t_juego += delta
	# --quieto=X (vitrinas): la nave se queda en esa fracción del ancho, para ver un rayo pegado
	if args.has("quieto") and juego != null and is_instance_valid(juego):
		for jq in juego.jugadores:
			jq.pos.x = GR.ANCHO * float(args["quieto"])
	# capturas
	if not _capturas.is_empty() and _t_juego >= float(_capturas[0]):
		_capturas.pop_front()
		await _guardar_captura("auto")
		if _capturas.is_empty():
			_salir_auto()


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).physical_keycode:
			KEY_F:
				if not (get_viewport().gui_get_focus_owner() is LineEdit):
					_conmutar_pantalla()
			KEY_F3:
				if juego != null and is_instance_valid(juego):
					juego.stats = not juego.stats
			KEY_F12:
				_guardar_captura("f12")


func _guardar_captura(prefijo: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://capturas"))
	var nombre := "res://capturas/%s_%s_n%02d_%05.1f.png" % [prefijo, Time.get_datetime_string_from_system().replace(":", "-"),
		juego.num if juego != null and is_instance_valid(juego) else 0, _t_juego]
	img.save_png(ProjectSettings.globalize_path(nombre))
	print("CAPTURA ", nombre)


func pausa() -> void:
	if juego == null or juego.pausado or _pausa_bloqueo > 0.0:
		return
	juego.pausado = true
	Sfx.play("ui_ok")
	var p := _overlay()
	var t := Estilo.etiqueta("PAUSA", 96)
	t.anchor_left = 0.08
	t.anchor_top = 0.12
	p.add_child(t)
	_menu(p, [["CONTINUAR", _reanudar], ["REINICIAR", func() -> void:
		_cerrar_overlay()
		_iniciar_juego()],
		["OPCIONES", func() -> void: opciones(func() -> void:
			_cerrar_overlay()
			juego.pausado = false
			pausa())],
		["SALIR", func() -> void:
			_cerrar_overlay()
			_salir_a_portada()]], Vector2(0.08, 0.4))


func _reanudar() -> void:
	_cerrar_overlay()
	juego.pausado = false
	_pausa_bloqueo = 0.4


func _overlay() -> Control:
	_cerrar_overlay()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.72)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(fondo)
	if juego != null and is_instance_valid(juego):
		# columna sólida a la izquierda: el menú no se encima a los paneles de los jugadores
		var ancho := maxf(juego.size.x, 1.0)
		var col := ColorRect.new()
		col.color = Color(0.02, 0.02, 0.025, 0.97)
		col.anchor_bottom = 1.0
		col.anchor_right = clampf(juego.rect_campo().position.x / ancho, 0.3, 0.5)
		overlay.add_child(col)
	capa.add_child(overlay)
	return overlay


func _cerrar_overlay() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null


func _salir_a_portada() -> void:
	if juego != null and is_instance_valid(juego):
		juego.queue_free()
	juego = null
	portada()


func _sin_vidas() -> void:
	if _auto:
		if continues > 0:
			continues -= 1
			juego.continuar_partida()
		else:
			_fin_partida(false)
		return
	juego.pausado = true
	var p := _overlay()
	var t := Estilo.etiqueta("CONTINUAR", 96)
	t.anchor_left = 0.08
	t.anchor_top = 0.14
	p.add_child(t)
	var cuenta := Estilo.etiqueta("9", 140, Estilo.NARANJA, Estilo.mono())
	cuenta.anchor_left = 0.08
	cuenta.anchor_top = 0.14
	cuenta.position.y = 100
	p.add_child(cuenta)
	var resto := Estilo.etiqueta("x%d" % continues, 40, Estilo.TENUE, Estilo.mono())
	resto.anchor_left = 0.08
	resto.anchor_top = 0.14
	resto.position = Vector2(140, 150)
	p.add_child(resto)
	var ops: Array = []
	if continues > 0:
		ops.append(["SÍ", func() -> void:
			continues -= 1
			_cerrar_overlay()
			juego.pausado = false
			juego.continuar_partida()])
	ops.append(["NO", func() -> void:
		_cerrar_overlay()
		_fin_partida(false)])
	_menu(p, ops, Vector2(0.08, 0.5))
	var ov := overlay
	for k in range(9, -1, -1):
		if not is_instance_valid(ov):
			return
		cuenta.text = str(k)
		await get_tree().create_timer(1.0).timeout
	if is_instance_valid(ov) and ov == overlay:
		_cerrar_overlay()
		_fin_partida(false)


func _nivel_terminado(res: Dictionary) -> void:
	var n: int = res["nivel"]
	Datos.marcar_nivel(juego.dificultad, mini(n + 1, Niveles.TOTAL))
	if _auto:
		var perdidas := 0
		for jj in juego.jugadores:
			perdidas += jj.muertes
		print("NIVEL %d COMPLETO  t=%.0fs  puntos=%d  balas_max=%d  vacio_max=%.1fs  balas_media=%.0f  vidas_perdidas=%d  continues=%d  jefe=%.0fs" % [n, juego.t_total, _puntos_total(),
			juego.balas.max_simultaneas, float(res.get("max_vacio", 0.0)), float(res.get("balas_media", 0.0)), perdidas - _muertes_antes, 2 - continues, float(res.get("t_jefe", 0.0))])
		_muertes_antes = perdidas
		_vacio_total = maxf(_vacio_total, float(res.get("max_vacio", 0.0)))
		_medias.append(float(res.get("balas_media", 0.0)))
		if n >= int(args.get("hasta", Niveles.TOTAL)) or n >= Niveles.TOTAL:
			if n >= Niveles.TOTAL:
				juego.iniciar_final()
			else:
				_fin_partida(true)
			return
		juego.siguiente_nivel()
		return
	if n >= Niveles.TOTAL:
		juego.iniciar_final()
		return
	juego.pausado = true
	var p := _overlay()
	_tabla_resultados(p, res, "NIVEL %02d" % n)
	_menu(p, [["SIGUIENTE", func() -> void:
		_cerrar_overlay()
		cfg_partida["nivel"] = n + 1
		_carga_entre_niveles(n + 1)]], Vector2(0.08, 0.78))


func _carga_entre_niveles(n: int) -> void:
	# precarga corta y sigue con la misma partida (puntos, vidas y potencia se conservan)
	var raza_j1: String = (juego.jugadores[0] as Jugador).raza
	var d := Niveles.nivel(n, raza_j1)
	var p := _overlay()
	var t := Estilo.etiqueta("NIVEL %02d" % n, 110)
	t.anchor_left = 0.08
	t.anchor_top = 0.36
	p.add_child(t)
	await get_tree().process_frame
	await get_tree().process_frame
	Modelos.precargar(Niveles.modelos(d))
	Sfx.pista(n)
	await get_tree().create_timer(0.5).timeout
	_cerrar_overlay()
	juego.siguiente_nivel()
	juego.pausado = false
	_pausa_bloqueo = 0.5


func _tabla_resultados(p: Control, res: Dictionary, titulo: String) -> void:
	var t := Estilo.etiqueta(titulo, 90)
	t.anchor_left = 0.08
	t.anchor_top = 0.08
	p.add_child(t)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.anchor_left = 0.08
	grid.anchor_top = 0.3
	grid.add_theme_constant_override("h_separation", 50)
	grid.add_theme_constant_override("v_separation", 12)
	p.add_child(grid)
	for h in ["", "PUNTOS", "ROCE", "INJERTOS", "CADENA", ""]:
		grid.add_child(Estilo.etiqueta(h, 30, Estilo.TENUE))
	for j in res["jugadores"]:
		grid.add_child(Estilo.etiqueta(Jugador.NOMBRES[j["nave"]], 40, GR.UI_COLOR[j["raza"]]))
		grid.add_child(Estilo.etiqueta("%09d" % int(j["puntos"]), 40, Estilo.TINTA, Estilo.mono()))
		grid.add_child(Estilo.etiqueta(str(j["roces"]), 40, Estilo.TINTA, Estilo.mono()))
		grid.add_child(Estilo.etiqueta(str(j["injertos"]), 40, Estilo.TINTA, Estilo.mono()))
		grid.add_child(Estilo.etiqueta(str(j.get("cadena", 0)), 40, Estilo.TINTA, Estilo.mono()))
		var med := []
		if j.get("sin_golpe", false):
			med.append("SIN GOLPE")
		if j.get("sin_bomba", false):
			med.append("SIN BOMBA")
		grid.add_child(Estilo.etiqueta("  ".join(PackedStringArray(med)), 30, Estilo.NARANJA))


func _puntos_total() -> int:
	var s := 0
	for j in juego.jugadores:
		s += j.puntos
	return s


func _final_terminado() -> void:
	_fin_partida(true)


func _fin_partida(gano: bool) -> void:
	var res := juego.resumen()
	var j1: Jugador = juego.jugadores[0]
	var puesto := 0
	if not args.has("prueba"):
		puesto = Datos.agregar_record(_puntos_total(), j1.nave, j1.raza, juego.dificultad, juego.num, juego.jugadores.size())
	if _auto:
		_fin_auto = true
		var media := 0.0
		for m in _medias:
			media += m
		media /= maxf(_medias.size(), 1)
		print("RESULTADO  nave=%s  nivel=%d  final=%s  puntos=%d  balas_max=%d  balas_media=%.0f  vacio_max=%.1fs  errores=%d  t_juego=%.0fs  t_real=%.0fs" % [
			",".join(PackedStringArray(cfg_partida["naves"])), juego.num, "SI" if gano and juego.num >= Niveles.TOTAL else "NO",
			_puntos_total(), juego.balas.max_simultaneas, media, _vacio_total, juego.errores.size(), _t_juego, _t_real])
		for e in juego.errores:
			print("ERROR ", e)
		if _capturas.is_empty():
			_salir_auto()
		return
	juego.pausado = true
	var p := _overlay()
	if gano and juego.num >= Niveles.TOTAL:
		(p.get_child(0) as ColorRect).color = Color(0, 0, 0, 1)
	_tabla_resultados(p, res, "FIN" if gano and juego.num >= Niveles.TOTAL else "FIN DE PARTIDA")
	if puesto > 0:
		var r := Estilo.etiqueta("RÉCORD #%d" % puesto, 44, Estilo.NARANJA)
		r.anchor_left = 0.08
		r.anchor_top = 0.62
		p.add_child(r)
	_menu(p, [["RÉCORDS", func() -> void:
		_salir_a_portada()
		records()], ["PORTADA", _salir_a_portada]], Vector2(0.08, 0.74))


func _salir_auto() -> void:
	await get_tree().process_frame
	get_tree().quit(0)
