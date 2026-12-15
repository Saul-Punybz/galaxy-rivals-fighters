class_name Juego
extends Control
## Una partida: el campo (SubViewport con el mundo 3D), los jugadores, los enemigos, el director
## del nivel (eventos por tiempo, intermedio y jefe), choques, recogidas, puntos y el HUD.
## La lógica corre a 60 Hz fijo en paso(); en modo rápido main llama paso() varias veces por cuadro.

signal nivel_terminado(resumen: Dictionary)
signal sin_vidas
signal pausa_pedida
signal final_terminado

const DIFICULTAD := {
	"asistido": {"dens": 0.55, "vel": 0.8, "cad": 0.7},
	"normal": {"dens": 1.0, "vel": 1.0, "cad": 1.0},
	"duro": {"dens": 1.35, "vel": 1.18, "cad": 1.2},
}

var config: Dictionary = {}          # {naves: [..], disps: [..], dificultad, nivel}
var jugadores: Array = []
var enemigos: Array = []
var items: Array = []                # {tipo, sub, pos, vel, t, nodo}
var balas: Balas
var rayos: Rayos
var efectos: Efectos
var fondo: Fondo
var hud
var nivel: Dictionary = {}
var num := 1
var dificultad := "normal"
var dens := 1.0
var dens_extra := 1.0
var vel_k := 1.0
var cad_k := 1.0
var hp_k := 1.0
var invencible := false
var bot = null                       # Bot (modo --auto)
var dibujar := true
var estado := "oleadas"              # oleadas · aviso · jefe · fin · final
var t_nivel := 0.0
var t_total := 0.0
var _ev_i := 0
var inter_hecho := false
var jefe_actual: Enemigo = null
var jefe_inter: Enemigo = null
var _aviso_t := 0.0
var _fin_t := 0.0
var _impacto := 0.0
var _sacudida := 0.0
var _cola_reanimar: Array = []       # {pos, t}
var _cols: Array = []                # rejilla por columnas para los choques
var bajas_nivel := 0
var roces_nivel := 0
var _desde_nucleo := 0
var errores: Array = []
var pausado := false
var manual := false                  # el paso lo da main (modo rápido)
var mundo: Node3D
var raiz_ent: Node3D
var vista: SubViewport
var tex_vista: TextureRect
var camara: Camera3D
var _cam_base: Vector3
var calidad := 1
var stats := false
var _fps_t := 0.0

const COLS := 12


func iniciar(cfg: Dictionary) -> void:
	config = cfg
	dificultad = String(cfg.get("dificultad", "normal"))
	invencible = bool(cfg.get("invencible", false))
	calidad = int(cfg.get("calidad", Datos.calidad))
	_armar_vista()
	for i in (cfg["naves"] as Array).size():
		var j := Jugador.new(self, i, cfg["naves"][i])
		j.asistido = dificultad == "asistido"
		var n: int = (cfg["naves"] as Array).size()
		j.pos = Vector2(GR.ANCHO * (i + 1) / (n + 1), 760)
		jugadores.append(j)
		j.crear_nodo(raiz_ent)
	cargar_nivel(int(cfg.get("nivel", 1)))
	if cfg.get("jefe", false):
		saltar_a_jefe()


func _armar_vista() -> void:
	vista = SubViewport.new()
	vista.own_world_3d = true
	vista.size = _tam_vista()
	vista.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][calidad]
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vista.disable_3d = false
	add_child(vista)
	mundo = Node3D.new()
	vista.add_child(mundo)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.33, 0.4)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = calidad >= Datos.MEDIA
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -30, 0)
	sol.light_energy = 1.3
	sol.light_color = Color(1.0, 0.96, 0.9)
	mundo.add_child(sol)
	var rel := DirectionalLight3D.new()
	rel.rotation_degrees = Vector3(-30, 150, 0)
	rel.light_energy = 0.35
	rel.light_color = Color(0.6, 0.7, 1.0)
	mundo.add_child(rel)
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.keep_aspect = Camera3D.KEEP_WIDTH
	camara.size = GR.ANCHO * GR.K
	camara.rotation_degrees = Vector3(-GR.PITCH, 0, 0)
	var adelante := Vector3(0, -sin(deg_to_rad(GR.PITCH)), -cos(deg_to_rad(GR.PITCH)))
	camara.position = -adelante * 80.0
	camara.near = 1.0
	camara.far = 300.0
	_cam_base = camara.position
	mundo.add_child(camara)
	fondo = Fondo.new()
	fondo.cantidad = [0.5, 0.8, 1.0][calidad]
	mundo.add_child(fondo)
	raiz_ent = Node3D.new()
	mundo.add_child(raiz_ent)
	efectos = Efectos.new()
	efectos.cantidad = [0.5, 0.8, 1.0][calidad]
	efectos.tope = [140, 220, 300][calidad]
	mundo.add_child(efectos)
	rayos = Rayos.new()
	mundo.add_child(rayos)
	balas = Balas.new()
	balas.juego = self
	balas.tope_enemigas = [1800, Balas.MAX_ENEMIGAS, Balas.MAX_ENEMIGAS][calidad]
	mundo.add_child(balas)
	tex_vista = TextureRect.new()
	tex_vista.texture = vista.get_texture()
	tex_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_vista.stretch_mode = TextureRect.STRETCH_SCALE
	tex_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex_vista)
	hud = Hud.new()
	hud.juego = self
	add_child(hud)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(_maquetar)
	_maquetar()


func _tam_vista() -> Vector2i:
	var k: float = [0.75, 1.0, 1.35][calidad]
	return Vector2i(int(GR.ANCHO * k), int(GR.ALTO * k))


## Campo 3:4 centrado; el resto para los paneles. Se rehace al cambiar el tamaño de la ventana.
func rect_campo() -> Rect2:
	var s := size
	if s.x <= 0 or s.y <= 0:
		s = Vector2(1600, 900)
	var alto := s.y - 24.0
	var ancho := alto * GR.ANCHO / GR.ALTO
	if ancho > s.x * 0.62:
		ancho = s.x * 0.62
		alto = ancho * GR.ALTO / GR.ANCHO
	return Rect2((s.x - ancho) * 0.5, (s.y - alto) * 0.5, ancho, alto)


func _maquetar() -> void:
	if tex_vista == null:
		return
	var r := rect_campo()
	tex_vista.position = r.position
	tex_vista.size = r.size
	if hud != null:
		hud.maquetar()


# ================================================================ nivel

func cargar_nivel(n: int) -> void:
	num = clampi(n, 1, Niveles.TOTAL)
	var raza_j1: String = (jugadores[0] as Jugador).raza if not jugadores.is_empty() else "imperio"
	nivel = Niveles.nivel(num, raza_j1)
	var d: Dictionary = DIFICULTAD[dificultad]
	var curva := float(num - 1) / float(Niveles.TOTAL - 1)
	dens = float(d["dens"]) * lerpf(1.1, 1.6, curva)
	vel_k = float(d["vel"]) * lerpf(0.95, 1.15, curva)
	cad_k = float(d["cad"]) * lerpf(1.2, 1.6, curva)
	hp_k = lerpf(1.0, 1.9, curva)
	balas.vel_mult = vel_k
	for e in enemigos:
		e.quitar_nodo()
	enemigos.clear()
	for it in items:
		if is_instance_valid(it["nodo"]):
			it["nodo"].queue_free()
	items.clear()
	balas.vaciar()
	rayos.vaciar()
	efectos.vaciar()
	estado = "oleadas"
	t_nivel = 0.0
	_ev_i = 0
	inter_hecho = false
	jefe_actual = null
	jefe_inter = null
	bajas_nivel = 0
	roces_nivel = 0
	_cola_reanimar.clear()
	for j in jugadores:
		j.roces = 0
		j.injertos_tomados = 0
	fondo.armar(nivel["fondo"], num)
	Sfx.musica(num)


func saltar_a_jefe() -> void:
	_ev_i = (nivel["eventos"] as Array).size()
	inter_hecho = true
	t_nivel = float(nivel["largo"])
	_empezar_aviso()


func _empezar_aviso() -> void:
	estado = "aviso"
	_aviso_t = 2.4
	Sfx.play("aviso")


# ================================================================ paso

func _physics_process(_dt: float) -> void:
	if manual or pausado:
		return
	paso(GR.PASO)
	if Entrada.pausa() and estado != "final":
		pausa_pedida.emit()


func _process(delta: float) -> void:
	if dibujar:
		dibujar_todo()
	if stats:
		_fps_t += delta


func paso(dt: float) -> void:
	if _impacto > 0.0:
		_impacto -= dt
		return
	t_total += dt
	if estado == "final":
		fondo.paso(dt, Enemigo.SCROLL * (1.0 + final_t * 1.5))
		_paso_final(dt)
		efectos.paso(dt)
		return
	fondo.paso(dt, Enemigo.SCROLL)
	# director del nivel
	if jefe_inter == null or jefe_inter.muerto:
		if estado == "oleadas":
			t_nivel += dt
	_director(dt)
	# jugadores
	for j in jugadores:
		var ent: Dictionary
		if bot != null:
			ent = bot.decidir(self, j)
		else:
			ent = Entrada.leer(config["disps"][j.idx], jugadores.size() == 1)
		j.paso(dt, ent)
	# enemigos
	var i := 0
	while i < enemigos.size():
		var e: Enemigo = enemigos[i]
		e.paso(dt)
		if e.muerto or e.fuera:
			if e.jefe and e.muerto:
				_jefe_vencido(e)
			e.quitar_nodo()
			enemigos.remove_at(i)
			continue
		i += 1
	# reanimación pendiente (Marchitos)
	var k := 0
	while k < _cola_reanimar.size():
		var c: Dictionary = _cola_reanimar[k]
		c["t"] = float(c["t"]) - dt
		if float(c["t"]) <= 0.0:
			var dsp := Enemigo.crear(self, "despojo", c["pos"], {"tipo": "baja", "v": 70}, false, hp_k)
			dsp.reanimable = false
			_agregar(dsp)
			efectos.corrosion(c["pos"], 50.0)
			_cola_reanimar.remove_at(k)
			continue
		k += 1
	# rayos: siguen a su dueño
	for r in rayos.lista:
		if r.has("sigue"):
			var due: Enemigo = r["sigue"]
			if due.muerto or due.fuera or (due.jefe and due.muriendo >= 0.0):
				r["vivo"] = false
			else:
				r["o"] = due.pos + (r["off"] as Vector2)
	rayos.paso(dt)
	_choques(dt)
	_paso_items(dt)
	efectos.paso(dt)
	_sacudida = maxf(0.0, _sacudida - dt * 25.0)
	# todos fuera
	var vivos := 0
	for j in jugadores:
		if j.vivo:
			vivos += 1
	if vivos == 0 and estado != "fin" and estado != "final":
		estado = "perdida"
		sin_vidas.emit()


func _director(dt: float) -> void:
	var evs: Array = nivel["eventos"]
	match estado:
		"oleadas":
			while _ev_i < evs.size() and float(evs[_ev_i]["t"]) <= t_nivel:
				_lanzar_evento(evs[_ev_i])
				_ev_i += 1
			if not inter_hecho and nivel.has("inter") and t_nivel >= float(nivel["inter"]["t"]):
				inter_hecho = true
				jefe_inter = Enemigo.crear_jefe(self, nivel["inter"]["clave"], nivel["inter"]["fac"], int(nivel["acto"]))
				_escalar_jefe(jefe_inter)
				_agregar(jefe_inter)
				Sfx.play("aviso")
			if t_nivel >= float(nivel["largo"]):
				var quedan := 0
				for e in enemigos:
					if not e.jefe:
						quedan += 1
				if quedan == 0 or t_nivel > float(nivel["largo"]) + 10.0:
					_empezar_aviso()
		"aviso":
			_aviso_t -= dt
			if _aviso_t <= 0.0:
				estado = "jefe"
				jefe_actual = Enemigo.crear_jefe(self, nivel["jefe"]["clave"], nivel["jefe"]["fac"], int(nivel["acto"]))
				_escalar_jefe(jefe_actual)
				_agregar(jefe_actual)
		"fin":
			_fin_t -= dt
			if _fin_t <= 0.0:
				estado = "terminado"
				nivel_terminado.emit(resumen())


func _escalar_jefe(e: Enemigo) -> void:
	var k := lerpf(1.8, 2.4, float(num - 1) / 11.0) * (0.7 if dificultad == "asistido" else 1.0)
	for f in e.fases:
		f["hp"] = float(f["hp"]) * k
	e.hpmax *= k
	e.hp = e.hpmax
	e.fase_hpmax = float(e.fases[0]["hp"])
	e.fase_hp = e.fase_hpmax


func _lanzar_evento(ev: Dictionary) -> void:
	var clave: String = ev["e"]
	if not Catalogo.ENEMIGOS.has(clave):
		errores.append("Evento con enemigo desconocido: " + clave)
		return
	var info: Dictionary = Catalogo.ENEMIGOS[clave]
	var n := int(ev["n"])
	if info.get("unico", false):
		n = 1
	var form: String = ev["form"]
	var sep := float(ev.get("sep", 60.0))
	var x0 := float(ev["x"]) * GR.ANCHO
	var mov: Dictionary = ev["mov"]
	for i in n:
		var c := (i - (n - 1) * 0.5)
		var off := Vector2.ZERO
		match form:
			"linea": off = Vector2(c * sep, 0)
			"cuna": off = Vector2(c * sep * 0.8, -absf(c) * sep * 0.6)
			"v": off = Vector2(c * sep * 0.8, absf(c) * sep * 0.6 - sep * 2.0)
			"columna": off = Vector2(0, -i * sep * 0.9)
			"par": off = Vector2(c * sep, 0)
			"fila": off = Vector2(i * sep, 0)
			_: off = Vector2(c * 20.0, -i * sep * 0.8)
		var p := Vector2(x0 + off.x, -40.0 + off.y)
		var m: Dictionary = mov.duplicate()
		match String(m.get("tipo", "baja")):
			"arco":
				var lado := float(m.get("lado", 1))
				p = Vector2((GR.ANCHO + 40.0) if lado > 0 else -40.0, 60.0 + absf(off.y) * 0.3 + i * 4.0)
				p.x += lado * i * sep * 0.7
			"cruza":
				var lado2 := float(m.get("lado", 1))
				p = Vector2((GR.ANCHO + 50.0 + i * sep) if lado2 > 0 else (-50.0 - i * sep), float(m.get("y", 150.0)))
			"entra":
				m["y_real"] = float(m.get("y", 180.0)) + off.y * 0.5 + 40.0
			"fijo":
				p.y = -40.0 + off.y - 30.0
		p.x = clampf(p.x, -300.0, GR.ANCHO + 300.0) if String(m.get("tipo", "")) in ["arco", "cruza"] else clampf(p.x, 24.0, GR.ANCHO - 24.0)
		var e := Enemigo.crear(self, clave, p, m, bool(ev.get("elite", false)) and i == 0, hp_k)
		_agregar(e)


func _agregar(e: Enemigo) -> void:
	enemigos.append(e)
	if raiz_ent != null:
		e.crear_nodo(raiz_ent)


# ================================================================ choques

func _choques(dt: float) -> void:
	# rejilla por columnas de los enemigos
	_cols.resize(COLS)
	for c in COLS:
		_cols[c] = []
	var ancho_col := GR.ANCHO / COLS
	for e in enemigos:
		if e.muerto or e.muriendo >= 0.0:
			continue
		var rr: float = e.r
		for pz in e.piezas:
			rr = maxf(rr, (pz["off"] as Vector2).length() + float(pz["r"]))
		var c0 := clampi(int((e.pos.x - rr) / ancho_col), 0, COLS - 1)
		var c1 := clampi(int((e.pos.x + rr) / ancho_col), 0, COLS - 1)
		for c in range(c0, c1 + 1):
			_cols[c].append(e)
	# balas del jugador contra enemigos
	balas.paso_jugador(dt, enemigo_cercano, _pegar)
	# rayos
	for r in rayos.lista:
		if not rayos.activo(r):
			continue
		if r["enemigo"]:
			for j in jugadores:
				if not j.vivo:
					continue
				var d := Rayos.distancia(r, j.pos)
				if r["amarre"]:
					if d < float(r["ancho"]) + 14.0:
						j.amarre = 0.25
				elif d < float(r["ancho"]) * 0.9 + j.hitbox():
					_golpe(j)
		elif float(r["dps"]) > 0.0:
			for e in enemigos:
				_rayo_contra(r, e, dt)
	# balas enemigas contra jugadores (y roce)
	var jp := PackedVector2Array()
	var jr := PackedFloat32Array()
	var ja := PackedInt32Array()
	for j in jugadores:
		jp.append(j.pos)
		jr.append(j.hitbox())
		ja.append(1 if j.vivo else 0)
	var res := balas.paso_enemigas(dt, jp, jr, ja, Jugador.ROCE_R)
	for gi in res[0]:
		_golpe(jugadores[gi])
	for ri in res[1]:
		jugadores[ri].rozar()
		roces_nivel += 1
		if randf() < 0.3:
			Sfx.play("roce")
	for fi in balas.paso_fichas(dt, jp, ja):
		jugadores[fi].sumar(20)
	# choque de cuerpo con naves enemigas
	for j in jugadores:
		if not j.vivo or j.invul > 0.0:
			continue
		for e in enemigos:
			if not e.jefe and e.clase() == "nave" and e.toca(j.pos, j.hitbox()):
				_golpe(j)
				break


func _pegar(q: Vector2, radio: float, dano: float, dueno: int, corr: float) -> bool:
	var c := clampi(int(q.x / (GR.ANCHO / COLS)), 0, COLS - 1)
	for e in _cols[c]:
		if e.toca(q, radio):
			e.recibir(dano, q, dueno, corr)
			if randf() < 0.25 and efectos != null:
				var col: Color = GR.UI_COLOR.get(jugadores[dueno].raza, Color.WHITE) if dueno >= 0 and dueno < jugadores.size() else Color.WHITE
				efectos.impacto(q, col)
				Sfx.play("impacto")
			return true
	return false


func _rayo_contra(r: Dictionary, e: Enemigo, dt: float) -> void:
	if e.muerto or e.muriendo >= 0.0 or (e.jefe and e.invul > 50.0):
		return
	var dano := float(r["dps"]) * dt
	var ancho := float(r["ancho"])
	for pz in e.piezas:
		if pz["viva"]:
			var pp: Vector2 = e.pos + (pz["off"] as Vector2)
			if Rayos.distancia(r, pp) < float(pz["r"]) + ancho:
				e.recibir(dano, pp, int(r["dueno"]), float(r.get("corr", 0.0)) * dt * 2.0)
				return
	if Rayos.distancia(r, e.pos) < e.r + ancho:
		e.recibir(dano, e.pos, int(r["dueno"]), float(r.get("corr", 0.0)) * dt * 2.0)
		if randf() < 0.2:
			efectos.impacto(e.pos + Vector2(randf_range(-e.r, e.r) * 0.5, e.r * 0.5), r["color"])


func _golpe(j: Jugador) -> void:
	var res := j.golpear()
	if res == "nada":
		return
	if res in ["vida", "fuera", "injerto"]:
		balas.cancelar(j.pos, 140.0, false)


# ================================================================ eventos de enemigos

func enemigo_muerto(e: Enemigo, dueno: int) -> void:
	var j: Jugador = jugadores[dueno] if dueno >= 0 and dueno < jugadores.size() else null
	if j != null:
		j.sumar(e.pts)
		j.contar_baja()
	bajas_nivel += 1
	_desde_nucleo += 1
	var grande := e.r > 30.0
	efectos.explosion(e.pos, e.r * 2.6, e.fac, grande)
	Sfx.play("boom_grande" if grande else "boom")
	if grande:
		sacudir(5.0)
	# Osario: lo que muere corroído estalla en serpientes aliadas
	if j != null and j.nave == "osario" and not e.corr.is_empty():
		for k in 4:
			var bi := balas.del_jugador(e.pos, Vector2.from_angle(TAU * k / 4.0 + randf()) * 300.0, Balas.GLOBO, Color(0.68, 0.3, 1.0, 0.7), 5.0, 2.5, dueno)
			if bi >= 0:
				balas.jug.comp[bi] = Balas.BUSCA
				balas.jug.a1[bi] = 7.0
				balas.jug.a2[bi] = 7.0
	# botín
	if e.elite:
		_soltar("injerto", e.pos, e.tipo_injerto())
		_soltar("nucleo", e.pos + Vector2(20, 0))
	elif randf() < 0.07 or _desde_nucleo >= 28:
		_soltar("nucleo", e.pos)
	# Marchitos: a veces se levantan
	if e.fac == "marchitos" and e.reanimable and e.clave != "despojo" and randf() < 0.25:
		_cola_reanimar.append({"pos": e.pos, "t": 0.9})


func pieza_destruida(e: Enemigo, pz: Dictionary, dueno: int) -> void:
	var p: Vector2 = e.pos + (pz["off"] as Vector2)
	efectos.explosion(p, float(pz["r"]) * 3.0, e.fac, true)
	Sfx.play("boom_grande")
	sacudir(6.0)
	if dueno >= 0 and dueno < jugadores.size():
		jugadores[dueno].sumar(5000)
	_soltar("nucleo", p)
	if randf() < 0.5:
		_soltar("injerto", p, e.tipo_injerto())


func cambio_de_fase(e: Enemigo) -> void:
	var n := balas.cancelar()
	rayos.vaciar(true)
	efectos.luz(e.pos, 260.0, (GR.COLOR.get(e.fac, GR.COLOR["imperio"])[0] as Color), 0.6, 0.6)
	if n > 0:
		Sfx.play("recoger")
	for j in jugadores:
		j.sumar(3000)


func _jefe_vencido(e: Enemigo) -> void:
	for j in jugadores:
		if j.vivo:
			j.sumar(e.pts)
	balas.cancelar()
	rayos.vaciar(true)
	if e == jefe_inter:
		_soltar("nucleo", e.pos)
		_soltar("injerto", e.pos + Vector2(30, 0), e.tipo_injerto())
		var caidos := jugadores.filter(func(x) -> bool: return not x.vivo)
		if not caidos.is_empty() and jugadores.size() > 1:
			_soltar("chispa", e.pos + Vector2(-30, 0))
		jefe_inter = null
	elif e == jefe_actual:
		estado = "fin"
		_fin_t = 3.5
		jefe_actual = null


func invocar(tipo: String, n: int, desde: Vector2) -> void:
	var vivos := 0
	for e in enemigos:
		if not e.jefe:
			vivos += 1
	if vivos > 40:
		return
	for i in n:
		var m := {"tipo": "arco", "lado": -1 if i % 2 == 0 else 1, "v": 170.0}
		if tipo == "enredadera_semilla":
			m = {"tipo": "persigue", "v": 150.0}
		var e := Enemigo.crear(self, tipo, desde + Vector2((i - (n - 1) * 0.5) * 40.0, 20), m, false, hp_k)
		e.entro = true
		e.t = 0.1
		if m["tipo"] == "arco":
			e.vel = Vector2((-1.0 if i % 2 == 0 else 1.0) * 150.0, 80.0)
		_agregar(e)


func reanimar(desde: Vector2, n: int) -> void:
	for i in n:
		_cola_reanimar.append({"pos": desde + Vector2(randf_range(-160, 160), randf_range(20, 120)), "t": 0.6 + i * 0.2})


func corroer_todos(cargas: int, dueno: int) -> void:
	for e in enemigos:
		e.corroer(cargas, 6.0, dueno)


func sonar_disparo_enemigo(_fac: String) -> void:
	Sfx.play("tiro_enemigo")


func pausa_impacto(t: float) -> void:
	_impacto = maxf(_impacto, t)


func sacudir(k: float) -> void:
	_sacudida = maxf(_sacudida, k)


# ================================================================ consultas

## Jugador vivo más cercano (o el centro abajo si no hay)
func objetivo(o: Vector2) -> Vector2:
	var best := Vector2(GR.ANCHO * 0.5, 760)
	var bd := INF
	for j in jugadores:
		if j.vivo:
			var d: float = o.distance_squared_to(j.pos)
			if d < bd:
				bd = d
				best = j.pos
	return best


func enemigo_cercano(p: Vector2, maxd := 99999.0) -> Vector2:
	var best := Vector2.INF
	var bd := maxd * maxd
	for e in enemigos:
		if e.muerto or e.muriendo >= 0.0 or e.pos.y < -20 or (e.jefe and e.invul > 50.0):
			continue
		var d: float = p.distance_squared_to(e.pos)
		if d < bd:
			bd = d
			best = e.pos
	return best


func enemigo_cercano_excepto(p: Vector2, maxd: float, excl: Array) -> Dictionary:
	var best: Dictionary = {}
	var bd := maxd * maxd
	for e in enemigos:
		if e in excl or e.muerto or e.muriendo >= 0.0 or e.pos.y < -20:
			continue
		var d: float = p.distance_squared_to(e.pos)
		if d < bd:
			bd = d
			best = {"pos": e.pos, "obj": e}
	return best


# ================================================================ recogidas

func _soltar(tipo: String, p: Vector2, sub := "") -> void:
	if tipo == "nucleo":
		_desde_nucleo = 0
	var it := {"tipo": tipo, "sub": sub, "pos": p, "vel": Vector2(randf_range(-40, 40), -90), "t": 0.0, "nodo": null}
	if raiz_ent != null:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.4 if tipo != "chispa" else 0.5
		s.height = 0.9
		s.radial_segments = 4
		s.rings = 2
		mi.mesh = s
		var c := Color(1.0, 0.95, 0.75)
		if tipo == "injerto":
			c = Jugador.INJERTO_COLOR.get(sub, Color.WHITE)
		elif tipo == "chispa":
			c = Color(0.7, 0.95, 1.0)
		mi.material_override = Modelos._mat(c, 0.0, 1.0, 1.6)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if tipo == "injerto":
			mi.scale = Vector3(1.4, 1.4, 1.4)
		var raiz := Node3D.new()
		raiz.add_child(mi)
		mi.rotation_degrees = Vector3(0, 0, 0)
		mi.position = Vector3(0, 0.6, 0)
		var halo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		halo.mesh = q
		var hm := ShaderMaterial.new()
		hm.shader = load("res://shaders/gas_luz.gdshader")
		halo.material_override = hm
		halo.set_instance_shader_parameter("tinte", c)
		halo.set_instance_shader_parameter("estado", Vector4(0.1, randf(), 1, 0.45))
		halo.scale = Vector3.ONE * (1.2 if tipo == "nucleo" else 1.7)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(halo)
		raiz_ent.add_child(raiz)
		it["nodo"] = raiz
	items.append(it)


func _paso_items(dt: float) -> void:
	var i := 0
	while i < items.size():
		var it: Dictionary = items[i]
		it["t"] = float(it["t"]) + dt
		var v: Vector2 = it["vel"]
		v.y = minf(v.y + 140.0 * dt, 70.0)
		v.x *= 0.98
		var p: Vector2 = it["pos"]
		var tomado: Jugador = null
		for j in jugadores:
			if not j.vivo:
				continue
			var d: float = p.distance_to(j.pos)
			if d < 22.0:
				tomado = j
				break
			if d < 80.0 and it["tipo"] != "injerto":
				v = v.lerp((j.pos - p).normalized() * 300.0, clampf(dt * 8.0, 0, 1))
		if tomado != null:
			_recoger(tomado, it)
			if is_instance_valid(it["nodo"]):
				it["nodo"].queue_free()
			items.remove_at(i)
			continue
		p += v * dt
		p.x = clampf(p.x, 10, GR.ANCHO - 10)
		it["pos"] = p
		it["vel"] = v
		if p.y > GR.ALTO + 30:
			if is_instance_valid(it["nodo"]):
				it["nodo"].queue_free()
			items.remove_at(i)
			continue
		i += 1


func _recoger(j: Jugador, it: Dictionary) -> void:
	Sfx.play("recoger")
	efectos.luz(j.pos, 40.0, Color(1, 0.95, 0.8), 0.2, 0.6)
	match String(it["tipo"]):
		"nucleo":
			j.subir_potencia()
		"injerto":
			j.tomar_injerto(it["sub"])
		"chispa":
			for o in jugadores:
				if not o.vivo:
					o.revivir()
					break


# ================================================================ dibujo y resumen

func dibujar_todo() -> void:
	for j in jugadores:
		j.actualizar_nodo(t_total)
	for e in enemigos:
		e.actualizar_nodo()
	for it in items:
		if it["nodo"] != null and is_instance_valid(it["nodo"]):
			var n: Node3D = it["nodo"]
			n.position = GR.a3d(it["pos"], 0.5)
			(n.get_child(0) as Node3D).rotation = Vector3(0.6, float(it["t"]) * 3.0, 0.0)
	balas.dibujar_todo()
	rayos.dibujar()
	if camara != null:
		camara.position = _cam_base + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * _sacudida * 0.03
	if hud != null:
		hud.actualizar()


func resumen() -> Dictionary:
	var r := {"nivel": num, "jugadores": []}
	for j in jugadores:
		r["jugadores"].append({"nave": j.nave, "raza": j.raza, "puntos": j.puntos, "roces": j.roces, "injertos": j.injertos_tomados, "vivo": j.vivo})
	return r


func continuar_partida() -> void:
	for j in jugadores:
		j.vivo = true
		j.vidas = Jugador.VIDAS
		j.invul = 3.0
		j.puntos = 0
		j.pos = Vector2(GR.ANCHO * (j.idx + 1) / (jugadores.size() + 1), 760)
	balas.cancelar(Vector2.ZERO, -1.0, false)
	estado = "jefe" if jefe_actual != null else ("aviso" if t_nivel >= float(nivel["largo"]) else "oleadas")


func siguiente_nivel() -> void:
	cargar_nivel(num + 1)
	for j in jugadores:
		j.pos = Vector2(GR.ANCHO * (j.idx + 1) / (jugadores.size() + 1), 760)
		j.invul = 2.0


# ================================================================ final

var final_t := 0.0
var _flota: Array = []          # {nodo, pos, vel}
var _final_emitido := false

## Cierre de la campaña hecho con el motor: la Singularidad colapsa en gas, la nave del jugador
## sale volando, la flota de su raza aparece detrás, fundido y FIN.
func iniciar_final() -> void:
	estado = "final"
	final_t = 0.0
	_final_emitido = false
	for e in enemigos:
		e.quitar_nodo()
	enemigos.clear()
	balas.vaciar()
	rayos.vaciar()
	jefe_actual = null
	jefe_inter = null
	var centro := Vector2(GR.ANCHO * 0.5, 200)
	for i in 14:
		efectos.gas(centro + Vector2.from_angle(randf() * TAU) * randf() * 90.0, randf_range(120, 220), Color(0.2, 0.22, 0.45),
			Color(0.5, 0.75, 1.0), 1.0, randf_range(2.5, 4.0), Vector2.from_angle(randf() * TAU) * 40.0, randf_range(-2.0, 0.5), 2.5, 0.9)
	efectos.luz(centro, 420.0, Color(0.5, 0.7, 1.0), 2.0, 1.2)
	Sfx.play("boom_grande")
	var raza: String = (jugadores[0] as Jugador).raza
	var naves: Array = Jugador.POR_RAZA[raza]
	var lista: Array = [[naves[0], 2.4], [naves[0], 2.4], [naves[1], 3.4], [naves[0], 2.4], [naves[1], 3.4], [naves[0], 2.4], ["titan_" + raza, 12.0]]
	for i in lista.size():
		var n := Modelos.instancia(lista[i][0], float(lista[i][1]))
		raiz_ent.add_child(n)
		var x := GR.ANCHO * 0.5 + (i - 3) * 80.0
		var p := Vector2(x, GR.ALTO + 120.0 + absf(i - 3) * 60.0 + (200.0 if i == 6 else 0.0))
		if i == 6:
			p.x = GR.ANCHO * 0.5
		_flota.append({"nodo": n, "pos": p, "vel": Vector2(0, -60.0 - randf() * 20.0), "espera": 1.5 + i * 0.25})


func _paso_final(dt: float) -> void:
	final_t += dt
	for j in jugadores:
		if not j.vivo:
			continue
		if final_t > 1.0:
			j.pos += Vector2((GR.ANCHO * 0.5 + (j.idx - (jugadores.size() - 1) * 0.5) * 60.0 - j.pos.x) * dt, -minf(600.0, (final_t - 1.0) * 220.0) * dt)
		j.invul = 0.0
		if randf() < 0.6:
			efectos.luz(j.pos + Vector2(0, 26), 26.0, GR.UI_COLOR[j.raza], 0.4, 0.7, 0.0, 1.0, Vector2(0, 120))
	for f in _flota:
		f["espera"] = float(f["espera"]) - dt
		if float(f["espera"]) > 0.0:
			continue
		f["vel"] = (f["vel"] as Vector2) + Vector2(0, -90.0) * dt
		f["pos"] = (f["pos"] as Vector2) + (f["vel"] as Vector2) * dt
		(f["nodo"] as Node3D).position = GR.a3d(f["pos"], 0.0)
		if randf() < 0.3:
			efectos.luz(f["pos"] + Vector2(0, 30), 30.0, GR.UI_COLOR[(jugadores[0] as Jugador).raza], 0.5, 0.5, 0.0, 1.0, Vector2(0, 80))
	if final_t > 11.0 and not _final_emitido:
		_final_emitido = true
		estado = "fin_campaña"
		final_terminado.emit()


func balas_en_pantalla() -> int:
	return balas.ene.n + balas.jug.n
