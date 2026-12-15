class_name Medir
extends RefCounted
## Mediciones de dificultad sin ventana (no escriben nada en user://):
##   godot --headless --path . -- --medir=jefes  [--semillas=3] [--dificultad=normal] [--niveles=1,4]
##       segundos que tarda cada una de las 6 naves en tumbar al jefe (bot "bueno", invencible,
##       jugando el nivel entero desde el principio). Mediana por casilla. Para afinar `k_jefe`.
##   godot --headless --path . -- --medir=bots   [--semillas=4] [--nave=heraldo] [--dificultad=normal] [--hasta=4]
##       campaña desde el nivel 1 con las vidas de la dificultad y sin continuar: bots "torpe" y
##       "bueno"; vidas perdidas por nivel y dónde se acaba la partida.
##   godot --headless --path . -- --medir=parado [--semillas=6] [--nave=heraldo]
##       un jugador quieto en el nivel 1: segundos hasta perder la primera vida y la partida.
##   godot --headless --path . -- --medir=salida [--semillas=30] [--niveles=1,2,3,4] [--dificultad=normal]
##       la prueba del nivel real (salida de 2 s para la nave pesada) con muchas semillas.

const NAVES := ["heraldo", "catedral", "carronero", "osario", "semilla", "tronco"]


static func correr(main: Node, args: Dictionary) -> void:
	Datos.solo_lectura = true
	var que := String(args.get("medir", "jefes"))
	var dif := String(args.get("dificultad", "normal"))
	var t0 := Time.get_ticks_msec()
	match que:
		"jefes":
			await _jefes(main, dif, int(args.get("semillas", 3)), _lista_int(String(args.get("niveles", "1,4"))))
		"bots":
			await _bots(main, dif, int(args.get("semillas", 4)), String(args.get("nave", "heraldo")), int(args.get("hasta", 4)),
				String(args.get("perfiles", "torpe,bueno")).split(","))
		"parado":
			await _parado(main, dif, int(args.get("semillas", 6)), String(args.get("nave", "heraldo")))
		"salida":
			await _salida(main, dif, int(args.get("semillas", 30)), _lista_int(String(args.get("niveles", "1,2,3,4"))),
				int(args.get("semilla0", 1)))
		_:
			print("medir: jefes · bots · parado · salida")
	print("(%.0f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))


static func _lista_int(s: String) -> Array:
	var out: Array = []
	for x in s.split(","):
		out.append(int(x))
	return out


static func juego(main: Node, naves: Array, nivel: int, dif: String, extra := {}) -> Juego:
	var j := Juego.new()
	j.manual = true
	j.dibujar = false
	main.add_child(j)
	var disps: Array = []
	for i in naves.size():
		disps.append("teclado" if i == 0 else "pad:%d" % (i - 1))
	var cfg := {"naves": naves, "disps": disps, "dificultad": dif, "nivel": nivel, "calidad": 0, "aspecto": 16.0 / 9.0}
	cfg.merge(extra, true)
	j.iniciar(cfg)
	# supuesto de la defensa nueva (la lleva otro hilo): 1 escudo, sin recarga gratis, y APOYO
	# no absorbe golpes
	j.defensa_medida = true
	for p in j.jugadores:
		(p as Jugador).cfg["recarga"] = 1.0e9
		(p as Jugador).escudo = mini((p as Jugador).escudo, 1)
	return j


static func _mediana(a: Array) -> float:
	if a.is_empty():
		return -1.0
	var b := a.duplicate()
	b.sort()
	return float(b[b.size() / 2]) if b.size() % 2 == 1 else (float(b[b.size() / 2 - 1]) + float(b[b.size() / 2])) * 0.5


## Segundos de jefe de una nave en un nivel (juega el nivel entero; invencible)
static func tiempo_jefe(main: Node, nave: String, nivel: int, dif: String, semilla: int) -> float:
	seed(semilla)
	var j := juego(main, [nave], nivel, dif, {"invencible": true})
	j.bot = Bot.new()
	j.bot.perfil = "bueno"
	var res := -1.0
	for k in 60 * 600:
		j.paso(GR.PASO)
		if j.estado in ["fin", "terminado"]:
			res = j.t_jefe
			break
	j.queue_free()
	return res


static func _jefes(main: Node, dif: String, semillas: int, niveles: Array) -> void:
	print("JEFES  dificultad=%s  semillas=%d  (mediana de segundos; bot bueno invencible)" % [dif, semillas])
	var cab := "nave        k_jefe"
	for n in niveles:
		cab += "   nivel %d" % n
	print(cab)
	for nave in NAVES:
		var fila := "%-10s  %5.2f " % [nave, float(Jugador.NAVES[nave].get("k_jefe", 1.0))]
		for n in niveles:
			var ts: Array = []
			for s in semillas:
				ts.append(tiempo_jefe(main, nave, n, dif, 1000 + s))
				await main.get_tree().process_frame
			ts.sort()
			fila += "   %5.0f [%s]" % [_mediana(ts), ",".join(PackedStringArray(ts.map(func(x): return "%.0f" % x)))]
		print(fila)


## Una campaña desde el nivel 1 hasta `hasta`, sin continuar. Devuelve {perdidas: [por nivel], llego, gano}
static func campana(main: Node, nave: String, dif: String, perfil: String, hasta: int, semilla: int) -> Dictionary:
	seed(semilla)
	var j := juego(main, [nave], 1, dif)
	j.bot = Bot.new()
	j.bot.perfil = perfil
	var marca := {"fin": false, "perdio": false}
	j.nivel_terminado.connect(func(_r: Dictionary) -> void: marca["fin"] = true)
	j.sin_vidas.connect(func() -> void: marca["perdio"] = true)
	var p: Jugador = j.jugadores[0]
	var perdidas: Array = []
	var antes := 0
	var gano := false
	var pasos := 0
	var en_jefe: Array = []
	var cascos: Array = []
	var m_prev := 0
	var jefe_n := 0
	while pasos < 60 * 60 * 25:
		j.paso(GR.PASO)
		pasos += 1
		if p.muertes > m_prev:
			m_prev = p.muertes
			if j.jefe_actual != null or j.estado == "aviso":
				jefe_n += 1
		if marca["perdio"]:
			perdidas.append(p.muertes - antes)
			en_jefe.append(jefe_n)
			cascos.append(p.golpes_nivel)
			break
		if marca["fin"]:
			marca["fin"] = false
			perdidas.append(p.muertes - antes)
			en_jefe.append(jefe_n)
			cascos.append(p.golpes_nivel)
			jefe_n = 0
			antes = p.muertes
			if j.num >= hasta:
				gano = true
				break
			j.siguiente_nivel()
	var llego := j.num
	var golpes := j.golpes_total
	print("    golpes por tipo ", j.golpes_tipo)
	j.queue_free()
	return {"perdidas": perdidas, "en_jefe": en_jefe, "llego": llego, "gano": gano, "golpes": golpes, "cascos": cascos}


static func _bots(main: Node, dif: String, semillas: int, nave: String, hasta: int, perfiles: Array) -> void:
	print("BOTS  dificultad=%s  nave=%s  semillas=%d  campaña 1..%d sin continuar" % [dif, nave, semillas, hasta])
	for perfil in perfiles:
		var por_nivel: Array = []
		for n in hasta:
			por_nivel.append([])
		var fines: Array = []
		var ganadas := 0
		for s in semillas:
			var r := campana(main, nave, dif, perfil, hasta, 2000 + s)
			await main.get_tree().process_frame
			var pp: Array = r["perdidas"]
			for k in pp.size():
				(por_nivel[k] as Array).append(pp[k])
			ganadas += int(r["gano"])
			fines.append("gana" if r["gano"] else "pierde en %d" % int(r["llego"]))
			print("  %s semilla %d: vidas perdidas por nivel %s (contra el jefe %s; golpes al casco %s de %d) → %s" % [perfil, s, str(pp), str(r["en_jefe"]), str(r["cascos"]), int(r["golpes"]), fines[fines.size() - 1]])
		var fila := "%-6s" % perfil
		for n in hasta:
			var a: Array = por_nivel[n]
			var suma := 0
			for x in a:
				suma += int(x)
			fila += "  n%d: %s" % [n + 1, ("%.1f vidas (%d corridas)" % [float(suma) / a.size(), a.size()]) if not a.is_empty() else "—"]
		print(fila, "  · termina %d de %d" % [ganadas, semillas])


static func _parado(main: Node, dif: String, semillas: int, nave: String) -> void:
	print("PARADO  dificultad=%s  nave=%s  nivel 1" % [dif, nave])
	var primeras: Array = []
	var fines: Array = []
	for s in semillas:
		seed(3000 + s)
		var j := juego(main, [nave], 1, dif)
		j.bot = Bot.new()
		j.bot.perfil = "parado"
		var p: Jugador = j.jugadores[0]
		var t1 := -1.0
		var tf := -1.0
		for k in 60 * 240:
			j.paso(GR.PASO)
			if t1 < 0.0 and p.muertes > 0:
				t1 = j.t_total
			if not p.vivo:
				tf = j.t_total
				break
		print("  semilla %d: golpes %d/%d casco %.0f vidas %d escudo %d ataques %s comunes ahora %d" % [s, p.golpes_nivel, j.golpes_total, p.casco, p.vidas, p.escudo, str(j.ataques_total), j.comunes_en_pantalla()])
		primeras.append(t1)
		fines.append(tf)
		j.queue_free()
		await main.get_tree().process_frame
	print("  primera vida perdida a los %s s (mediana %.0f) · partida perdida a los %s s" % [
		str(primeras.map(func(x): return snappedf(x, 0.1))), _mediana(primeras), str(fines.map(func(x): return snappedf(x, 0.1)))])


## La prueba del nivel real con semillas: devuelve [instantes sin salida, detalle del primero]
static func salida_nivel(main: Node, t: Pruebas, num: int, dif: String, semilla: int) -> Array:
	seed(semilla)
	var j := juego(main, ["catedral"], num, dif, {"invencible": true})
	j.bot = Bot.new()
	j.bot.perfil = "atento"
	var p: Jugador = j.jugadores[0]
	var sin := 0
	var peor := ""
	for paso in 60 * 75:
		if paso == 60 * 45:
			j.saltar_a_jefe()
		j.paso(GR.PASO)
		p.furia = 0.0
		if paso % 15 == 0 and not t._hay_salida(j, p.pos, float(p.cfg["vel"])):
			sin += 1
			if peor == "":
				peor = "t %.2f balas %d pos %s jefe %s" % [j.t_nivel, j.balas.ene.n, str(p.pos), j.jefe_actual.clave if j.jefe_actual != null else "-"]
				if OS.has_environment("GR_VOLCAR"):
					for i in j.balas.ene.n:
						print("   bala %s vel %s r %.1f edad %.2f vida %.2f" % [str(j.balas.ene.pos[i].round()), str(j.balas.ene.vel[i].round()), j.balas.ene.rad[i], j.balas.ene.edad[i], j.balas.ene.vida[i]])
					for a in j.ataques:
						print("   ataque ", a, " ahora ", j.t_total)
					for e in j.enemigos:
						print("   enemigo %s pos %s forma %s emb %s" % [e.clave, str(e.pos.round()), e.forma, e._emb])
				for r in j.rayos.lista:
					peor += " [rayo enemigo %s ancho %.0f ang %.2f t %.2f aviso %.2f dur %.2f]" % [str(r["enemigo"]), float(r["ancho"]), float(r["ang"]), float(r["t"]), float(r["aviso"]), float(r["dur"])]
	j.queue_free()
	return [sin, peor]


static func _salida(main: Node, dif: String, semillas: int, niveles: Array, s0: int) -> void:
	var t := Pruebas.new()
	t._main = main
	print("SALIDA  dificultad=%s  semillas=%d" % [dif, semillas])
	for num in niveles:
		var fallas := 0
		for s in semillas:
			var r := salida_nivel(main, t, num, dif, s0 + s)
			await main.get_tree().process_frame
			if int(r[0]) > 0:
				fallas += 1
				print("  nivel %d semilla %d: %d instantes sin salida; primero %s" % [num, s0 + s, int(r[0]), r[1]])
		print("nivel %d: %d de %d semillas con instantes sin salida" % [num, fallas, semillas])
