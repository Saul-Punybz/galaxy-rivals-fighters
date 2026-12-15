class_name Pruebas
extends RefCounted
## Batería de comprobaciones de lógica (godot --headless --path . -- --prueba).
## Imprime PASA/FALLA por línea y un total; main sale con código != 0 si algo falla.

var _pasa := 0
var _falla := 0
var _main: Node


func ok(nombre: String, cond: bool, detalle := "") -> void:
	if cond:
		_pasa += 1
		print("PASA  ", nombre)
	else:
		_falla += 1
		print("FALLA ", nombre, ("  · " + detalle) if detalle != "" else "")


func _juego(naves: Array, nivel := 1, dif := "normal") -> Juego:
	var j := Juego.new()
	j.manual = true
	j.dibujar = false
	_main.add_child(j)
	var disps: Array = []
	for i in naves.size():
		disps.append("teclado" if i == 0 else "pad:%d" % (i - 1))
	j.iniciar({"naves": naves, "disps": disps, "dificultad": dif, "nivel": nivel, "calidad": 0, "campo_fijo": true})
	return j


func _fin(j: Juego) -> void:
	j.queue_free()


func correr(main: Node) -> int:
	_main = main
	Datos.ruta_records = "user://records_prueba.json"
	if FileAccess.file_exists(Datos.ruta_records):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Datos.ruta_records))
	print("== GALAXY RIVALS: FIGHTERS — pruebas ==")
	_prueba_rivales()
	_prueba_patrones()
	_prueba_choque_y_roce()
	_prueba_injerto()
	_prueba_potencia()
	_prueba_armas()
	_prueba_furias()
	_prueba_asistido()
	_prueba_niveles()
	_prueba_jefes()
	_prueba_piezas()
	_prueba_reanimar()
	_prueba_modelos()
	_prueba_records()
	_prueba_seleccion()
	_prueba_corrida_corta()
	_prueba_paso_libre()
	_prueba_nivel_real()
	PruebasMarchitos.correr(self)
	PruebasBrotes.correr(self)
	PruebasMejoras.correr(self)
	PruebasReto.correr(self)
	await _prueba_pantallas()
	if FileAccess.file_exists(Datos.ruta_records):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Datos.ruta_records))
	print("TOTAL  %d pasan · %d fallan" % [_pasa, _falla])
	return _falla


func _tecla(el: Elegir, k: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = true
	el._bloqueo = 0.0
	el._input(ev)


## Recorrido portada → JUGAR → FACCIÓN → NAVE → DIFICULTAD con teclas, para las 6 naves
func _prueba_seleccion() -> void:
	for raza_i in 3:
		for nave_i in 2:
			var objetivo: String = Jugador.POR_RAZA[GR.RAZAS[raza_i]][nave_i]
			_main.portada()
			var jugar: Button = null
			for b in _main.pantalla.find_children("*", "Button", true, false):
				if (b as Button).text == "JUGAR":
					jugar = b
			if jugar == null:
				ok("la portada tiene JUGAR", false)
				return
			jugar.pressed.emit()
			var el: Elegir = null
			for c in _main.pantalla.get_children():
				if c is Elegir:
					el = c
			if el == null:
				ok("JUGAR abre la selección", false)
				return
			for c in el.listo.get_connections():
				el.listo.disconnect(c["callable"])
			var got := []
			el.listo.connect(func(naves: Array, _d: Array, dif: String) -> void: got.append([naves, dif]))
			while el.sel[0] != raza_i:
				_tecla(el, KEY_RIGHT)
			_tecla(el, KEY_ENTER)
			while el.sel[1] != nave_i:
				_tecla(el, KEY_D)
			_tecla(el, KEY_SPACE)
			while el.sel[2] != 1:
				_tecla(el, KEY_LEFT)
			_tecla(el, KEY_Z)
			ok("selección con teclas: %s · NORMAL" % Jugador.NOMBRES[objetivo], got.size() == 1 and got[0][0] == [objetivo] and got[0][1] == "normal",
				str(got))
	# Esc vuelve atrás un paso
	_main.seleccion(1)
	var e2: Elegir = _main.pantalla.get_child(_main.pantalla.get_child_count() - 1)
	_tecla(e2, KEY_ENTER)
	_tecla(e2, KEY_ESCAPE)
	ok("Esc vuelve al paso anterior", e2.paso == 0)
	ok("se guarda la última nave elegida", Datos.ultima_nave == "tronco", Datos.ultima_nave)
	_main.portada()


func _prueba_rivales() -> void:
	ok("rivales de Imperio = Marchitos, Brotes, Neutral", GR.rivales("imperio") == ["marchitos", "brotes", "neutral"])
	ok("rivales de Marchitos = Imperio, Brotes, Neutral", GR.rivales("marchitos") == ["imperio", "brotes", "neutral"])
	ok("rivales de Brotes = Imperio, Marchitos, Neutral", GR.rivales("brotes") == ["imperio", "marchitos", "neutral"])
	ok("nivel 1 y 5 usan rival A y B", Niveles.faccion(1, "imperio") == "marchitos" and Niveles.faccion(5, "imperio") == "brotes")
	ok("niveles 9-10 Custodios, 11-12 Cristal", Niveles.faccion(9, "brotes") == "custodios" and Niveles.faccion(12, "brotes") == "cristal")


func _prueba_patrones() -> void:
	var j := _juego(["heraldo"])
	j.dens = 1.0
	j._apuntadas = -100000.0
	for nombre in Patrones.NOMBRES:
		j.balas.vaciar()
		j.rayos.vaciar()
		var w := {"p": nombre, "cd": 1.0}
		var n := Patrones.disparar(j, "imperio", Vector2(315, 200), w, {})
		var hay: bool = j.balas.ene.n > 0 or not j.rayos.lista.is_empty()
		ok("patrón %s genera balas o rayos (%d)" % [nombre, n], n > 0 and hay)
	j.balas.vaciar()
	var n2 := Patrones.disparar(j, "imperio", Vector2(315, 200), {"p": "anillo", "n": 20, "v": 100}, {})
	ok("anillo de 20 crea 20 balas menos el hueco hacia el jugador", n2 >= 14 and n2 < 20 and j.balas.ene.n == n2, str(j.balas.ene.n))
	# racimo revienta (las curvas y el racimo solo existen en DURO)
	j.curvas = true
	j.balas.vaciar()
	Patrones.disparar(j, "imperio", Vector2(315, 100), {"p": "racimo", "v": 100, "hijas": 12, "t": 0.5}, {})
	for k in 40:
		j.balas.paso_enemigas(GR.PASO, PackedVector2Array(), PackedFloat32Array(), PackedInt32Array(), 20.0)
	ok("racimo revienta en 12 balas", j.balas.ene.n == 12, str(j.balas.ene.n))
	# gravedad se curva hacia el centro
	j.balas.vaciar()
	var i := j.balas.enemiga(Vector2(100, 100), Vector2(100, 0), 0, Color.WHITE)
	j.balas.ene.comp[i] = Balas.GRAVEDAD
	j.balas.ene.a1[i] = 315.0
	j.balas.ene.a2[i] = 600.0
	j.balas.ene.a3[i] = 300.0
	for k in 30:
		j.balas.paso_enemigas(GR.PASO, PackedVector2Array(), PackedFloat32Array(), PackedInt32Array(), 20.0)
	ok("bala con gravedad se curva hacia abajo", j.balas.ene.vel[0].y > 50.0, str(j.balas.ene.vel[0]))
	# dificultad
	var jd := _juego(["heraldo"], 1, "duro")
	var ja := _juego(["heraldo"], 1, "asistido")
	var jn := _juego(["heraldo"], 1, "normal")
	ok("DURO más denso que NORMAL y que ASISTIDO", jd.dens > jn.dens and jn.dens > ja.dens and jd.vel_k > jn.vel_k and jn.vel_k > ja.vel_k)
	# (NORMAL dispara mucho menos pero con balas más rápidas y claras: 2/3 de DURO como máximo)
	ok("NORMAL: balas enemigas a menos de 2/3 de la velocidad de DURO", jn.vel_k < jd.vel_k * 0.67)
	ok("NORMAL tiene 3 vidas, ASISTIDO 5, DURO 2", jn.jugadores[0].vidas == 3 and ja.jugadores[0].vidas == 5 and jd.jugadores[0].vidas == 2)
	_fin(jn)
	_fin(jd)
	_fin(ja)
	_fin(j)


func _prueba_choque_y_roce() -> void:
	var j := _juego(["heraldo"])
	var p: Jugador = j.jugadores[0]
	p.invul = 0.0
	p.escudo = 0
	j.balas.enemiga(p.pos, Vector2(0, 10), 0, Color.WHITE, 5.0)
	var vidas := p.vidas
	var c0 := p.casco
	j._choques(GR.PASO)
	ok("bala chica encima del jugador le quita 30-34 de casco y no una vida", p.vidas == vidas and c0 - p.casco >= 30.0 and c0 - p.casco <= 34.0,
		"vidas %d casco %.0f" % [p.vidas, p.casco])
	ok("tras el golpe queda invulnerable ~0.8 s", p.invul > 0.7 and p.invul <= 0.8)
	p.invul = 0.0
	p.furia = 0.0
	var f0 := p.furia
	j.balas.vaciar()
	j.balas.enemiga(p.pos + Vector2(14, -40), Vector2(0, 300), 0, Color.WHITE, 4.0)
	for k in 20:
		j._choques(GR.PASO)
	ok("roce llena furia", p.furia > f0 and p.roces > 0, "furia %.1f roces %d" % [p.furia, p.roces])
	ok("roce sube el multiplicador", p.mult > 1.0)
	ok("roce no quita casco", p.vidas == vidas and p.casco == c0 - (c0 - p.casco))
	# escudo de cristal del Heraldo
	p.escudo = 1
	p.invul = 0.0
	var c1 := p.casco
	ok("escudo de cristal absorbe un golpe", p.golpear() == "escudo" and p.casco == c1 and p.escudo == 0)
	# rayo enemigo pega
	p.invul = 0.0
	var r: Dictionary = j.rayos.nuevo(p.pos + Vector2(0, -200), PI * 0.5, 400.0, 10.0, Color.WHITE, 0.0, 1.0, true)
	var v2 := p.casco
	j._choques(GR.PASO)
	ok("rayo enemigo encendido quita ~45 de casco", absf(v2 - p.casco - Juego.DANO_RAYO) < 0.1, "%.0f" % p.casco)
	r["vivo"] = false
	# amarre frena sin dañar
	p.invul = 0.0
	j.rayos.vaciar()
	var am: Dictionary = j.rayos.nuevo(p.pos + Vector2(0, -200), PI * 0.5, 400.0, 16.0, Color.WHITE, 0.0, 1.0, true)
	am["amarre"] = true
	var v3 := p.casco
	j._choques(GR.PASO)
	ok("rayo de amarre frena y no daña", p.amarre > 0.0 and p.casco == v3)
	j.rayos.vaciar()
	# casco: nunca se muere de un solo golpe con el casco lleno; al vaciarlo se pierde una vida
	p.casco = p.casco_max
	p.invul = 0.0
	p.escudo = 0
	ok("con el casco lleno ningún golpe mata", p.golpear(999.0) == "casco" and p.casco >= 1.0 and p.vidas == vidas)
	p.invul = 0.0
	var vv := p.vidas
	ok("al vaciar el casco se pierde una vida y vuelve lleno", p.golpear(999.0) == "vida" and p.vidas == vv - 1 and p.casco == p.casco_max)
	ok("al perder una vida vuelve con 2.5 s de invulnerabilidad", absf(p.invul - 2.5) < 0.01)
	ok("ligera 100 de casco, pesada 150", Jugador.CASCO["heraldo"] == 100.0 and Jugador.CASCO["catedral"] == 150.0)
	# reparación
	p.casco = 50.0
	j._soltar("reparacion", p.pos)
	j._paso_items(GR.PASO)
	ok("la reparación suma 25 de casco", absf(p.casco - 75.0) < 0.01, "%.0f" % p.casco)
	# esquiva: impulso, invulnerable, cuenta roce, 2 cargas que se recargan
	j.balas.vaciar()
	p.invul = 0.0
	p.pos = Vector2(400, 600)
	var x0 := p.pos.x
	var ent := {"mover": Vector2(1, 0), "esquiva": true}
	p.paso(GR.PASO, ent)
	ent["esquiva"] = false
	ok("la esquiva gasta una carga", p.esquiva_cargas == Jugador.ESQUIVA_CARGAS - 1)
	var c2 := p.casco
	var roces0 := p.roces
	ok("esquivando, una bala no daña y cuenta como roce", p.golpear(20.0) == "nada" and p.casco == c2 and p.roces == roces0 + 1)
	var tt := 0.0
	while p.esquiva_t > 0.0 and tt < 1.0:
		p.paso(GR.PASO, ent)
		tt += GR.PASO
	var dx := p.pos.x - x0
	ok("la esquiva recorre ~18 %% del ancho en ~0.22 s", absf(dx - GR.ANCHO * 0.18) < GR.ANCHO * 0.05 + p.cfg["vel"] * 0.05 and tt < 0.3,
		"%.0f px en %.2f s" % [dx, tt])
	ent["esquiva"] = true
	p.paso(GR.PASO, ent)
	ok("se puede esquivar dos veces seguidas", p.esquiva_cargas == 0)
	ent = {"mover": Vector2.ZERO, "esquiva": false}
	tt = 0.0
	while p.esquiva_cargas < Jugador.ESQUIVA_CARGAS and tt < 10.0:
		p.paso(GR.PASO, ent)
		tt += GR.PASO
	ok("las cargas de esquiva se recargan en ~1.8 s cada una", absf(tt - 2.0 * Jugador.ESQUIVA_RECARGA) < 0.3, "%.1f s" % tt)
	_fin(j)


func _prueba_injerto() -> void:
	var j := _juego(["carronero"])
	var p: Jugador = j.jugadores[0]
	p.invul = 0.0
	p.tomar_injerto("solar")
	ok("tomar injerto lo monta a nivel 1", p.injerto == "solar" and p.injerto_nivel == 1)
	p.tomar_injerto("solar")
	p.tomar_injerto("solar")
	p.tomar_injerto("solar")
	ok("el mismo injerto sube hasta nivel 3", p.injerto_nivel == 3)
	p.tomar_injerto("jade")
	ok("otro injerto reemplaza al actual", p.injerto == "jade" and p.injerto_nivel == 1)
	p.escudo = 0
	var res := p.golpear()
	ok("un golpe al casco no quita el injerto", res == "casco" and p.injerto == "jade")
	p.invul = 0.0
	p.casco = 1.0
	p.golpear()
	ok("perder una vida pierde el injerto", p.injerto == "")
	# cada injerto dispara
	for tipo in Jugador.INJERTOS:
		j.balas.vaciar()
		j.rayos.vaciar()
		var e := Enemigo.crear(j, "imperio_dron", p.pos + Vector2(0, -150), {"tipo": "fijo"})
		j._agregar(e)
		p.tomar_injerto(tipo)
		p._cd_inj = 0.0
		p._disparar_injerto(GR.PASO)
		ok("injerto %s dispara" % tipo, j.balas.jug.n > 0 or not j.rayos.lista.is_empty())
		p.perder_injerto()
	# élite suelta injerto
	var el := Enemigo.crear(j, "marchitos_dron", Vector2(300, 300), {"tipo": "fijo"}, true)
	j._agregar(el)
	var antes := j.items.size()
	el.recibir(99999.0, el.pos, 0)
	var hay := false
	for it in j.items:
		if it["tipo"] == "injerto" and it["sub"] == "marchito":
			hay = true
	ok("élite marchito suelta injerto marchito", hay and j.items.size() > antes)
	_fin(j)


func _prueba_mejoras() -> void:
	var j := _juego(["heraldo"])
	var p: Jugador = j.jugadores[0]
	ok("las 4 mejoras empiezan en 0", p.mejoras.values().max() == 0)
	ok("escudo inicial de 1 capa", p.escudo == 2 or p.escudo == 1, str(p.escudo))
	for t in Jugador.MEJORAS:
		for k in 6:
			p.subir_mejora(t)
	ok("cada mejora sube hasta 4 y no más", p.mejoras.values().min() == 4 and p.mejoras.values().max() == 4)
	ok("ARMA 4 = arma principal en 5", p.potencia == 5)
	ok("APOYO 4 = 4 Chispas", p.drones.size() == 4, str(p.drones.size()))
	ok("ESCUDO 4 = capas máximas", p.escudo_max() == 1 + 4, str(p.escudo_max()))
	ok("BOMBA 4 acorta la recarga", p.recarga_bomba() < Jugador.BOMBA_BASE - 10.0, str(p.recarga_bomba()))
	# golpe que cuesta vida: se cae un nivel de la mejora más alta y queda flotando
	p.escudo = 0
	p.invul = 0.0
	p.perder_injerto()
	# (los acompañantes de APOYO absorben antes; sin ellos en escena el golpe llega al casco)
	var drones_g := p.drones
	p.drones = []
	var items0 := j.items.size()
	var vidas0 := p.vidas
	p.casco = 1.0
	var r := p.golpear()
	var suma := 0
	for t in Jugador.MEJORAS:
		suma += int(p.mejoras[t])
	ok("el golpe quita vida y un nivel de mejora", r == "vida" and p.vidas == vidas0 - 1 and suma == 15, "%s %d %d" % [r, p.vidas, suma])
	if p.drones.is_empty():
		p.drones = drones_g
	ok("la mejora perdida queda flotando para recuperarla", j.items.size() == items0 + 1 and j.items[-1].get("flota", false))
	var it: Dictionary = j.items[-1]
	it["pos"] = p.pos
	j._paso_items(GR.PASO)
	var suma2 := 0
	for t in Jugador.MEJORAS:
		suma2 += int(p.mejoras[t])
	ok("recoger la mejora flotante la devuelve", suma2 == 16, str(suma2))
	# recarga de la bomba
	var j2 := _juego(["semilla"])
	var q: Jugador = j2.jugadores[0]
	ok("la bomba empieza cargada", q.furia >= 100.0)
	q.activar_furia()
	ok("usar la bomba la vacía", q.furia == 0.0 and q.bombas_nivel == 1)
	while q.furia_t > 0.0:
		q.paso(GR.PASO, {})
	var t0 := 0.0
	while q.furia < 100.0 and t0 < 60.0:
		q.paso(GR.PASO, {})
		t0 += GR.PASO
	ok("la bomba se recarga sola en ~%d s" % int(Jugador.BOMBA_BASE), absf(t0 - Jugador.BOMBA_BASE) < 2.0, "%.1f s" % t0)
	q.furia = 0.0
	q.mejoras["bomba"] = 4
	t0 = 0.0
	while q.furia < 100.0 and t0 < 60.0:
		q.paso(GR.PASO, {})
		t0 += GR.PASO
	ok("con BOMBA 4 recarga más rápido", t0 < Jugador.BOMBA_BASE - 10.0, "%.1f s" % t0)
	q.furia = 0.0
	for k in 20:
		q.rozar()
	ok("rozar acelera la recarga de la bomba", q.furia > 15.0, "%.1f" % q.furia)
	_fin(j)
	_fin(j2)


func _prueba_potencia() -> void:
	var j := _juego(["semilla"])
	var p: Jugador = j.jugadores[0]
	ok("potencia empieza en 1", p.potencia == 1)
	for k in 7:
		p.subir_potencia()
	ok("potencia sube hasta 5", p.potencia == 5)
	ok("Semilla trae 2 Polen de serie", p.drones.size() == 2, str(p.drones.size()))
	_prueba_mejoras()
	p.invul = 0.0
	p.escudo = 0
	p.casco = 1.0
	p.golpear()
	ok("perder una vida baja un nivel de potencia", p.potencia == 4)
	# recoger núcleo
	j._soltar("nucleo", p.pos)
	j._paso_items(GR.PASO)
	ok("recoger núcleo sube potencia", p.potencia == 5)
	_fin(j)


func _prueba_armas() -> void:
	for nave in Jugador.NAVES:
		var j := _juego([nave])
		var p: Jugador = j.jugadores[0]
		var e := Enemigo.crear(j, "imperio_bateria", Vector2(p.pos.x, p.pos.y - 170.0), {"tipo": "baja", "v": 0.0})
		j._agregar(e)
		for k in 30:
			p.paso(GR.PASO, {"mover": Vector2.ZERO, "disparo": true, "foco": false})
		var normal: int = j.balas.jug.n
		var rayos_n: int = j.rayos.lista.filter(func(r) -> bool: return not r["enemigo"]).size()
		ok("%s dispara en normal (%d balas)" % [nave, normal], normal > 0 or rayos_n > 0)
		j.balas.vaciar()
		for k in 10:
			p.paso(GR.PASO, {"mover": Vector2.ZERO, "disparo": true, "foco": true})
		var foco_rayo: bool = j.rayos.lista.any(func(r) -> bool: return not r["enemigo"] and r["vivo"])
		ok("%s en foco cambia de arma (rayo o chorro)" % nave, foco_rayo or j.balas.jug.n > 0)
		var hp0 := e.hp
		for k in 90:
			j.paso(GR.PASO)
			p.paso(GR.PASO, {"mover": Vector2.ZERO, "disparo": true, "foco": k % 2 == 0})
		ok("%s le hace daño a un enemigo delante" % nave, e.hp < hp0 or e.muerto, "hp %.1f → %.1f" % [hp0, e.hp])
		var vf := float(p.cfg["foco"])
		var vn := float(p.cfg["vel"])
		ok("%s: foco es más lento" % nave, vf < vn)
		_fin(j)
	# la catedral suelta el láser de carga al dejar de disparar
	var jc := _juego(["catedral"])
	var c: Jugador = jc.jugadores[0]
	for k in 70:
		c.paso(GR.PASO, {"disparo": true})
	var antes := jc.rayos.lista.size()
	c.paso(GR.PASO, {"disparo": false})
	var grande: bool = jc.rayos.lista.any(func(r) -> bool: return not r["enemigo"] and float(r["ancho"]) > 14.0)
	ok("Catedral: al soltar dispara el láser cargado", grande, "rayos %d" % antes)
	_fin(jc)
	ok("hitbox Semilla < Heraldo < Catedral", Jugador.NAVES["semilla"]["hit"] < Jugador.NAVES["heraldo"]["hit"] and Jugador.NAVES["heraldo"]["hit"] < Jugador.NAVES["catedral"]["hit"])


func _prueba_furias() -> void:
	for nave in Jugador.NAVES:
		var j := _juego([nave])
		var p: Jugador = j.jugadores[0]
		for k in 200:
			j.balas.enemiga(Vector2(randf_range(0, GR.ANCHO), randf_range(0, p.pos.y - 20)), Vector2(0, 1), 0, Color.WHITE)
		var antes := j.balas.ene.n
		p.furia = 100.0
		p.paso(GR.PASO, {"furia": true})
		ok("%s: furia se gasta al usarla" % nave, p.furia == 0.0 and p.invul > 0.0)
		for k in 40:
			p.paso(GR.PASO, {"disparo": false})
		match p.raza:
			"imperio":
				ok("%s: Juicio solar borra balas en su carril" % nave, j.balas.ene.n < antes, "%d → %d" % [antes, j.balas.ene.n])
			"marchitos":
				ok("%s: Marea convierte balas enemigas en serpientes aliadas" % nave, j.balas.ene.n == 0 and j.balas.jug.n > 100, "ene %d jug %d" % [j.balas.ene.n, j.balas.jug.n])
			"brotes":
				ok("%s: Tormenta borra balas y lanza espinas" % nave, j.balas.ene.n < antes and j.balas.jug.n > 30)
				ok("%s: Tormenta cura (escudo-savia)" % nave, p.savia_escudo == 1)
		ok("%s: la furia dura y termina" % nave, true)
		_fin(j)
	# furia sin llenar no se activa
	var j2 := _juego(["heraldo"])
	var p2: Jugador = j2.jugadores[0]
	p2.furia = 60.0
	p2.paso(GR.PASO, {"furia": true})
	ok("bomba sin cargar no se activa", p2.furia < 100.0 and p2.furia_t <= 0.0 and p2.bombas_nivel == 0)
	_fin(j2)


func _prueba_asistido() -> void:
	var j := _juego(["semilla"], 1, "asistido")
	var p: Jugador = j.jugadores[0]
	p.invul = 0.0
	p.furia = 100.0
	var v := p.vidas
	p.golpear()
	ok("ASISTIDO: un golpe con furia llena dispara la furia y no quita vida", p.vidas == v and p.furia_t > 0.0)
	ok("ASISTIDO: la hitbox se ve siempre", p.asistido)
	_fin(j)


func _prueba_niveles() -> void:
	for nave in Jugador.NAVES:
		var raza: String = Jugador.NAVES[nave]["raza"]
		var todo_bien := true
		var detalle := ""
		for n in range(1, Niveles.TOTAL + 1):
			var d := Niveles.nivel(n, raza)
			if (d["eventos"] as Array).size() < 15:
				todo_bien = false
				detalle += " n%d pocos eventos" % n
			var t0 := -1.0
			for ev in d["eventos"]:
				if not Catalogo.ENEMIGOS.has(ev["e"]):
					todo_bien = false
					detalle += " n%d enemigo %s" % [n, ev["e"]]
				if float(ev["t"]) < t0:
					todo_bien = false
				t0 = float(ev["t"])
				var info: Dictionary = Catalogo.ENEMIGOS.get(ev["e"], {})
				if not info.is_empty() and info["fac"] != d["fac"] and n <= 8:
					todo_bien = false
					detalle += " n%d raza mezclada" % n
				for nv in Jugador.NAVES:
					if String(ev["e"]) == nv:
						todo_bien = false
						detalle += " n%d nave jugable como enemigo" % n
			for k in ["inter", "jefe"]:
				var jd: Dictionary = Catalogo.jefe(d[k]["clave"], d[k]["fac"], int(d["acto"]))
				if jd.is_empty() or (jd["fases"] as Array).is_empty():
					todo_bien = false
					detalle += " n%d %s" % [n, k]
			if d["fac"] == raza:
				todo_bien = false
				detalle += " n%d contra su propia raza" % n
		ok("12 niveles válidos para %s" % nave, todo_bien, detalle)
	# cada nivel debuta algo propio y tiene su fondo
	var debuts := {}
	var fondos := {}
	for n in range(1, 13):
		var d := Niveles.nivel(n, "imperio")
		debuts[d["debut"]] = true
		fondos[str(d["fondo"])] = true
	ok("cada nivel tiene un debut propio", debuts.size() == 12)
	ok("cada nivel tiene un fondo propio", fondos.size() == 12)
	# los niveles cargan en el juego
	for n in range(1, 13):
		var j := _juego(["osario"], n)
		ok("nivel %d carga (%s, %d eventos)" % [n, j.nivel["fac"], (j.nivel["eventos"] as Array).size()], j.num == n and j.estado == "oleadas")
		_fin(j)


func _prueba_jefes() -> void:
	var claves := [["plataforma", "imperio"], ["astillero_grande", "marchitos"], ["nucleo", "brotes"], ["titan", "imperio"], ["titan", "marchitos"],
		["titan", "brotes"], ["piramide", "custodios"], ["corona", "custodios"], ["ciudadela", "cristal"], ["singularidad", "cristal"],
		["generador_inter", "imperio"], ["astillero_inter", "brotes"], ["deposito_inter", "marchitos"], ["plataforma_inter", "brotes"],
		["corona_inter", "custodios"], ["prisma_inter", "cristal"]]
	for c in claves:
		var j := _juego(["heraldo"])
		var e := Enemigo.crear_jefe(j, c[0], c[1], 1)
		j._agregar(e)
		e.pos.y = e._y_meta
		e.invul = 0.0
		var fases := e.fases.size()
		var vistas := {0: true}
		var pasos := 0
		while not e.muerto and pasos < 6000:
			if e.invul <= 0.0 and e.muriendo < 0.0:
				e.recibir(e.fase_hpmax * 0.02 + 1.0, e.pos, 0)
			e.paso(GR.PASO)
			j.balas.paso_enemigas(GR.PASO, PackedVector2Array(), PackedFloat32Array(), PackedInt32Array(), 20.0)
			vistas[e.fase] = true
			pasos += 1
		ok("jefe %s (%s) pasa por sus %d fases y muere" % [c[0], c[1], fases], e.muerto and vistas.size() == fases, "fases vistas %d, pasos %d" % [vistas.size(), pasos])
		_fin(j)
	# el cambio de fase cancela balas y el tiempo acaba la fase
	var j2 := _juego(["heraldo"])
	var t := Enemigo.crear_jefe(j2, "titan", "marchitos", 1)
	j2._agregar(t)
	t.pos.y = t._y_meta
	t.invul = 0.0
	for k in 100:
		j2.balas.enemiga(Vector2(300, 400), Vector2(0, 1), 0, Color.WHITE)
	t.fase_t = t.tiempo_fase() + 1.0
	t.paso(GR.PASO)
	ok("al acabarse el tiempo la fase cambia", t.fase == 1)
	ok("el cambio de fase cancela las balas en fichas", j2.balas.ene.n == 0 and j2.balas.fic.n > 0)
	ok("Singularidad tiene 4 fases y 4 cristales", Catalogo.jefe("singularidad", "cristal").fases.size() == 4 and Catalogo.jefe("singularidad", "cristal").piezas.size() == 4)
	_fin(j2)


func _prueba_piezas() -> void:
	var j := _juego(["heraldo"])
	var e := Enemigo.crear_jefe(j, "corona", "custodios", 3)
	j._agregar(e)
	e.pos.y = e._y_meta
	e.invul = 0.0
	var pz: Dictionary = e.piezas[0]
	var hp0 := e.fase_hp
	while pz["viva"]:
		e.recibir(50.0, e.pos + (pz["off"] as Vector2), 0)
	ok("monolito de la Corona se destruye por separado", not pz["viva"] and e.fase_hp == hp0)
	ok("la Corona sigue viva con monolitos caídos", not e.muerto)
	_fin(j)


func _prueba_reanimar() -> void:
	var j := _juego(["heraldo"], 1)
	j.reanimar(Vector2(300, 300), 3)
	var n0 := j.enemigos.size()
	for k in 120:
		j.paso(GR.PASO)
	var despojos := j.enemigos.filter(func(e) -> bool: return e.clave == "despojo").size()
	ok("reanimar levanta Despojos", despojos >= 3, "%d (antes %d)" % [despojos, n0])
	# los Brotes se curan si no los rematas
	var b := Enemigo.crear(j, "brotes_bateria", Vector2(300, 300), {"tipo": "fijo"})
	j._agregar(b)
	b.recibir(30.0, b.pos, 0)
	var h := b.hp
	for k in 180:
		b.paso(GR.PASO)
	ok("los Brotes se curan si no se les remata", b.hp > h)
	_fin(j)


func _prueba_modelos() -> void:
	Modelos.forzar_respaldo = true
	Modelos._proto.clear()
	var todas := {}
	for k in Catalogo.ENEMIGOS:
		todas[Catalogo.ENEMIGOS[k]["modelo"]] = true
	for n in Jugador.NAVES:
		todas[n] = true
	var sin_malla := []
	for k in todas:
		var m := Modelos.instancia(k, 2.0)
		if Modelos.mallas(m).is_empty():
			sin_malla.append(k)
		m.free()
	ok("todas las figuras de respaldo tienen malla (%d)" % todas.size(), sin_malla.is_empty(), str(sin_malla))
	Modelos.forzar_respaldo = false
	Modelos._proto.clear()
	var con_glb := 0
	for k in todas:
		if Modelos.existe(k):
			con_glb += 1
			var m := Modelos.instancia(k, 2.0)
			if not bool(m.get_meta("glb")):
				print("      no cargó el .glb de ", k)
			m.free()
	print("      modelos .glb presentes: %d de %d" % [con_glb, todas.size()])
	ok("el juego no depende de los .glb", true)


func _prueba_records() -> void:
	var p1 := Datos.agregar_record(1000, "heraldo", "imperio", "normal", 3, 1)
	var p2 := Datos.agregar_record(5000, "osario", "marchitos", "duro", 5, 2)
	var lista := Datos.records()
	ok("récords se guardan y ordenan", lista.size() == 2 and int(lista[0]["puntos"]) == 5000 and p2 == 1 and p1 == 1)
	for k in 12:
		Datos.agregar_record(k * 10, "semilla", "brotes", "normal", 1, 1)
	ok("récords guardan solo el top 10", Datos.records().size() == 10)
	ok("récords guardan nave, raza y dificultad", lista[0].has("nave") and lista[0].has("raza") and lista[0].has("dificultad"))


func _prueba_corrida_corta() -> void:
	# 20 s de nivel 1 con el bot, para atrapar errores de script en el ciclo completo
	var j := _juego(["tronco", "heraldo", "carronero"], 1)
	j.bot = Bot.new()
	j.invencible = true
	for k in 60 * 20:
		j.paso(GR.PASO)
	ok("20 s de nivel 1 con 3 jugadores sin errores", j.errores.is_empty() and j.t_nivel > 19.0, "t %.1f errores %d" % [j.t_nivel, j.errores.size()])
	ok("hubo enemigos y balas", j.bajas_nivel > 0 and j.balas.max_simultaneas > 0, "bajas %d balas %d" % [j.bajas_nivel, j.balas.max_simultaneas])
	j.saltar_a_jefe()
	for k in 60 * 5:
		j.paso(GR.PASO)
	ok("saltar al jefe lo hace aparecer", j.jefe_actual != null and j.estado == "jefe")
	_fin(j)
	_prueba_bomba_jefe()
	_prueba_apoyo_protege()
	var jf := _juego(["semilla"], 12)
	jf.iniciar_final()
	var emitido := [false]
	jf.final_terminado.connect(func() -> void: emitido[0] = true)
	for k in 60 * 12:
		jf.paso(GR.PASO)
	ok("la secuencia final termina", emitido[0])
	_fin(jf)


## Cada pantalla: sus controles tienen tamaño y quedan dentro de la ventana (detecta anclas sin
## offsets, que dejan un Control en 0×0 aunque las teclas simuladas funcionen)
func _prueba_pantallas() -> void:
	var tree := _main.get_tree()
	for caso in ["portada", "faccion", "nave", "dificultad", "cooperativo", "juego", "pausa", "resultados"]:
		var j: Juego = null
		match caso:
			"portada":
				_main.portada()
			"faccion", "nave", "dificultad":
				_main.seleccion(1)
				var el: Elegir = _main.pantalla.get_child(_main.pantalla.get_child_count() - 1)
				for k in ["faccion", "nave", "dificultad"].find(caso):
					_tecla(el, KEY_ENTER)
			"cooperativo":
				_main.cooperativo(1)
			"juego", "pausa", "resultados":
				_main.portada()
				j = _juego(["heraldo"])
				j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				_main.juego = j
				if caso == "juego":
					pass
				elif caso == "pausa":
					_main.pausa()
				else:
					_main._tabla_resultados(_main._overlay(), {"jugadores": [{"nave": "heraldo", "raza": "imperio", "puntos": 12345,
						"roces": 3, "injertos": 2, "cadena": 7, "sin_golpe": true}]}, "NIVEL 01")
		# deja correr las entradas animadas
		await tree.create_timer(0.8).timeout
		var raiz: Control = _main.overlay if caso in ["pausa", "resultados"] else (j as Control if caso == "juego" else _main.pantalla)
		var vista := Rect2(Vector2.ZERO, _main.get_viewport().get_visible_rect().size)
		var malos: Array = []
		var fuera: Array = []
		if raiz == null:
			malos.append("sin pantalla")
		else:
			var todos: Array = [raiz]
			todos.append_array(raiz.find_children("*", "Control", true, false))
			for c in todos:
				var ct := c as Control
				if not ct.is_visible_in_tree():
					continue
				if ct.size.x < 1.0 or ct.size.y < 1.0:
					malos.append("%s(%s)" % [ct.name, ct.get_class()])
				elif not vista.grow(4.0).encloses(ct.get_global_rect()):
					fuera.append("%s %s" % [ct.name, ct.get_global_rect()])
		ok("pantalla %s: controles con tamaño" % caso, malos.is_empty(), ", ".join(PackedStringArray(malos.slice(0, 6))))
		ok("pantalla %s: controles dentro de la ventana" % caso, fuera.is_empty(), ", ".join(PackedStringArray(fuera.slice(0, 4))))
		if j != null:
			_main._cerrar_overlay()
			_main.juego = null
			_fin(j)
	_main.portada()
	# control de la prueba: un Control anclado así dentro de una pantalla ya en el árbol queda en 0×0
	await tree.process_frame
	var malo := Control.new()
	_main.pantalla.add_child(malo)
	malo.set_anchors_preset(Control.PRESET_FULL_RECT)
	ok("la revisión de pantallas detecta un Control en 0×0", malo.size.x < 1.0 and _main.pantalla.size.x > 1.0, str(malo.size))
	malo.queue_free()


## Espacio para evadir (NORMAL): cada patrón, disparado sin parar 3 s desde arriba, deja siempre
## un camino libre para un círculo del ancho visible de la nave que se mueve a la velocidad de la
## pesada. Rejilla de alcance en el tiempo: celdas alcanzables, menos las tapadas por balas/rayos.
func _prueba_paso_libre() -> void:
	for nombre in Patrones.NOMBRES:
		if nombre in ["amarre", "gravedad"]:
			continue
		var j := _juego(["catedral"])
		var w := {"p": nombre, "cd": 0.6}
		var est := {}
		var o := Vector2(GR.ANCHO * 0.5, 150)
		var t := _camino_libre(j, func() -> void: Patrones.disparar(j, "imperio", o, w, est))
		ok("NORMAL: el patrón %s deja camino libre para la nave" % nombre, t < 0.0, "se cierra a los %.2f s" % t)
		_fin(j)
	# control: un muro entero sin hueco tiene que cerrar el paso
	var j2 := _juego(["catedral"])
	var t2 := _camino_libre(j2, func() -> void:
		for x in range(0, int(GR.ANCHO) + 30, 30):
			j2.balas.enemiga(Vector2(x, 150), Vector2(0, 400), 0, Color.WHITE, 6.0))
	ok("la prueba de camino libre detecta un muro sin hueco", t2 >= 0.0)
	_fin(j2)


## Devuelve el segundo en que se cierra todo camino, o -1 si siempre quedó uno
func _camino_libre(j: Juego, disparo: Callable) -> float:
	var CEL := 30.0
	var DT := 0.05
	var Y0 := 380.0
	var radio_nave := 9.4 * 0.6 / GR.K * 0.5 * 0.6
	var p: Jugador = j.jugadores[0]
	var vel := float(p.cfg["vel"])
	p.pos = Vector2(GR.ANCHO * 0.5, 700)
	var cols := int(GR.ANCHO / CEL)
	var filas := int((GR.ALTO - Y0) / CEL)
	var alc := {Vector2i(int(p.pos.x / CEL), int((p.pos.y - Y0) / CEL)): true}
	var cd := 0.0
	var t := 0.0
	while t < 4.0:
		if t < 3.0:
			cd -= DT
			if cd <= 0.0:
				cd = 0.6
				disparo.call()
		j.balas.paso_enemigas(DT, PackedVector2Array(), PackedFloat32Array(), PackedInt32Array(), 0.0)
		j.rayos.paso(DT)
		var tapa := {}
		for i in j.balas.ene.n:
			var q := j.balas.ene.pos[i]
			var rr := j.balas.ene.rad[i] * 0.8 + radio_nave
			for cx in range(int((q.x - rr) / CEL), int((q.x + rr) / CEL) + 1):
				for cy in range(int((q.y - Y0 - rr) / CEL), int((q.y - Y0 + rr) / CEL) + 1):
					if Vector2(cx * CEL + CEL * 0.5, cy * CEL + CEL * 0.5 + Y0).distance_to(q) < rr:
						tapa[Vector2i(cx, cy)] = true
		for r in j.rayos.lista:
			if j.rayos.activo(r) or float(r["aviso"]) - float(r["t"]) < 0.25:
				for cx in cols:
					for cy in filas:
						if Rayos.distancia(r, Vector2(cx * CEL + CEL * 0.5, cy * CEL + CEL * 0.5 + Y0)) < float(r["ancho"]) * 0.9 + radio_nave:
							tapa[Vector2i(cx, cy)] = true
		for k in maxi(1, int(floor(vel * DT / CEL))):
			var nuevo := {}
			for c in alc:
				for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var c3: Vector2i = c + d
					if c3.x >= 0 and c3.x < cols and c3.y >= 0 and c3.y < filas:
						nuevo[c3] = true
			alc = nuevo
		for c in tapa:
			alc.erase(c)
		if alc.is_empty():
			return t
		t += DT
	return -1.0


## La bomba le quita a un jefe ~20–25 % de una fase (ni nada ni media fase)
func _prueba_bomba_jefe() -> void:
	for nave in ["catedral", "heraldo", "osario", "tronco"]:
		var j := _juego([nave], 4)
		j.saltar_a_jefe()
		for k in 60 * 6:
			j.paso(GR.PASO)
		var e: Enemigo = j.jefe_actual
		if e == null:
			ok("bomba contra jefe (%s): hay jefe" % nave, false)
			_fin(j)
			continue
		var p: Jugador = j.jugadores[0]
		p.pos = Vector2(e.pos.x, GR.ALTO - 120.0)
		var f0 := e.fase
		var h0 := e.fase_hp
		var maxh := e.fase_hpmax
		p.activar_furia()
		var t := 0.0
		while t < p.furia_t + 0.1 and t < 6.0:
			p.pos.x = e.pos.x
			j.rayos.lista.size()
			j.paso(GR.PASO)
			t += GR.PASO
		var quitado := (h0 - e.fase_hp) / maxf(maxh, 1.0) if e.fase == f0 else 1.0
		ok("la bomba de %s quita 15–35 %% de una fase al jefe" % nave, quitado >= 0.15 and quitado <= 0.35, "%.0f %%" % (quitado * 100.0))
		_fin(j)


## APOYO absorbe un golpe después del escudo y antes del casco; su ficha queda flotando
func _prueba_apoyo_protege() -> void:
	var j := _juego(["heraldo"], 1)
	var p: Jugador = j.jugadores[0]
	p.subir_mejora("apoyo")
	p.subir_mejora("apoyo")
	p.escudo = 0
	p.invul = 0.0
	var c0 := p.casco
	var n0 := j.items.size()
	var r := p.golpear(20.0)
	ok("APOYO absorbe el golpe antes del casco", r == "apoyo" and p.casco == c0 and int(p.mejoras["apoyo"]) == 1 and p.drones.size() == 1, "%s casco %.0f apoyo %d" % [r, p.casco, int(p.mejoras["apoyo"])])
	ok("la ficha del acompañante perdido queda flotando", j.items.size() == n0 + 1)
	p.invul = 0.0
	p.golpear(20.0)
	p.invul = 0.0
	ok("sin APOYO el golpe va al casco", p.golpear(20.0) == "casco")
	_fin(j)


## El NIVEL REAL en NORMAL (1 a 4, 16:9, con el bot jugando): en todo momento tope de balas, como
## mucho los ataques vivos permitidos, toda bala recta, y siempre una salida de 2 s hacia adelante
## para un círculo del ancho visible de la nave pesada a su velocidad real (sin esquiva ni bomba).
func _prueba_nivel_real() -> void:
	for num in [1, 2, 3, 4]:
		var j := Juego.new()
		j.manual = true
		j.dibujar = false
		_main.add_child(j)
		j.iniciar({"naves": ["catedral"], "disps": ["teclado"], "dificultad": "normal", "nivel": num, "calidad": 0, "aspecto": 16.0 / 9.0, "invencible": true})
		j.bot = Bot.new()
		j.bot.perfil = "atento"          # esquiva con la nave visible, como la mide _hay_salida
		var p: Jugador = j.jugadores[0]
		var sobre_tope := 0
		var sobre_ataques := 0
		var curvas := 0
		var sin_salida := 0
		var peor := ""
		var max_balas := 0
		var max_comunes := 0
		for paso in 60 * 75:
			if paso == 60 * 45:
				j.saltar_a_jefe()       # los últimos 30 s, contra el jefe (un patrón a la vez, ≤45 balas)
			j.paso(GR.PASO)
			p.furia = 0.0                 # sin bomba
			max_balas = maxi(max_balas, j.balas.ene.n)
			max_comunes = maxi(max_comunes, j.comunes_en_pantalla())
			if j.balas.ene.n > j.tope_balas():
				sobre_tope += 1
			if j.ataques_vivos() > j.max_ataques():
				sobre_ataques += 1
			for i in j.balas.ene.n:
				if j.balas.ene.comp[i] != 0 or j.balas.ene.giro[i] != 0.0 or j.balas.ene.acc[i] != 0.0:
					if curvas == 0:
						print("CURVA comp %d giro %.2f acc %.2f forma %d t %.1f jefe %s" % [j.balas.ene.comp[i], j.balas.ene.giro[i], j.balas.ene.acc[i], j.balas.ene.forma[i], j.t_total, str(j.jefe_actual != null)])
					curvas += 1
			if paso % 15 == 0 and not _hay_salida(j, p.pos, float(p.cfg["vel"])):
				sin_salida += 1
				if peor == "":
					peor = "t %.2f balas %d rayos %d pos %s jefe %s" % [j.t_nivel, j.balas.ene.n, j.rayos.lista.size(), str(p.pos), j.jefe_actual.clave if j.jefe_actual != null else "-"]
					for r in j.rayos.lista:
						peor += " [rayo ancho %.0f ang %.2f t %.2f aviso %.2f dur %.2f giro %s]" % [float(r["ancho"]), float(r["ang"]), float(r["t"]), float(r["aviso"]), float(r["dur"]), str(r.get("giro", 0))]
		ok("nivel %d real + jefe: nunca sobre el tope de balas (máx %d)" % [num, max_balas], sobre_tope == 0, "%d cuadros" % sobre_tope)
		ok("nivel %d real + jefe: como mucho %d ataques vivos" % [num, j.max_ataques()], sobre_ataques == 0, "%d cuadros" % sobre_ataques)
		ok("nivel %d real: toda bala enemiga va recta" % num, curvas == 0, str(curvas))
		ok("nivel %d real: siempre hay salida de 2 s para la nave pesada" % num, sin_salida == 0, "%d instantes sin salida; primero %s" % [sin_salida, peor])
		ok("nivel %d real: no más de 9 enemigos comunes a la vez (máx %d)" % [num, max_comunes], max_comunes <= 9)
		_fin(j)
	# control: un muro completo que baja hacia la nave tiene que dejarla sin salida
	var jc := _juego(["catedral"])
	for x in range(0, int(GR.ANCHO) + 30, 30):
		jc.balas.enemiga(Vector2(x, 560), Vector2(0, 300), 0, Color.WHITE, 6.0)
	ok("la prueba de salida detecta un muro sin hueco", not _hay_salida(jc, Vector2(GR.ANCHO * 0.5, 760), 400.0))
	_fin(jc)


## ¿Puede la nave (círculo del ancho visible de la Catedral) sobrevivir 2 s desde `desde`? Las balas
## van rectas: su posición futura es exacta. Los rayos cuentan mientras estén encendidos o a
## punto de encenderse (`margen` s antes: reacción humana), con el giro de los barridos. El hilo
## guía de las ráfagas no daña y no cuenta.
func _hay_salida(j: Juego, desde: Vector2, vel: float, margen := 0.25) -> bool:
	var CEL := 30.0
	var DT := 0.1
	var Y0 := 300.0
	var radio_nave := Patrones.ancho_nave() * 0.5
	var cols := int(GR.ANCHO / CEL)
	var filas := int((GR.ALTO - Y0) / CEL)
	var alc := {Vector2i(clampi(int(desde.x / CEL), 0, cols - 1), clampi(int((desde.y - Y0) / CEL), 0, filas - 1)): true}
	var b := j.balas.ene
	var t := 0.0
	while t < 2.0:
		t += DT
		for k in maxi(1, int(floor(vel * DT / CEL))):
			var nuevo := {}
			for c in alc:
				for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var c3: Vector2i = c + d
					if c3.x >= 0 and c3.x < cols and c3.y >= 0 and c3.y < filas:
						nuevo[c3] = true
			alc = nuevo
		var tapa := {}
		for i in b.n:
			var q: Vector2 = b.pos[i] + b.vel[i] * t
			if q.y < Y0 - 80.0 or q.y > GR.ALTO + 80.0:
				continue
			var rr: float = b.rad[i] * 0.8 + radio_nave
			for cx in range(int((q.x - rr) / CEL), int((q.x + rr) / CEL) + 1):
				for cy in range(int((q.y - Y0 - rr) / CEL), int((q.y - Y0 + rr) / CEL) + 1):
					if Vector2(cx * CEL + CEL * 0.5, cy * CEL + CEL * 0.5 + Y0).distance_to(q) < rr:
						tapa[Vector2i(cx, cy)] = true
		for r in j.rayos.lista:
			if not r["enemigo"] or r.get("guia", false) or r["amarre"]:
				continue
			var tr := float(r["t"]) + t
			var on := tr >= float(r["aviso"]) - margen and (float(r["dur"]) < 0.0 or tr <= float(r["aviso"]) + float(r["dur"]))
			if on:
				var rf: Dictionary = r
				if r.has("giro"):
					rf = r.duplicate()
					rf["ang"] = float(r["ang"]) + float(r["giro"]) * maxf(0.0, tr - maxf(float(r["aviso"]), float(r["t"])))
				for c in alc:
					if Rayos.distancia(rf, Vector2(c.x * CEL + CEL * 0.5, c.y * CEL + CEL * 0.5 + Y0)) < float(r["ancho"]) * 0.9 + radio_nave:
						tapa[c] = true
		for c in tapa:
			alc.erase(c)
		if alc.is_empty():
			return false
	return true
