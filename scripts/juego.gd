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
	# vel: velocidad de las balas enemigas · apuntadas: tope de balas apuntadas al jugador por segundo
	# fuerza: multiplicador del daño del jugador · jefe: vida de los jefes
	"asistido": {"dens": 0.55, "vel": 0.55, "cad": 0.6, "minimo": 4, "vidas": 5, "apuntadas": 4.0, "fuerza": 2.2, "jefe": 4.4},
	"normal": {"dens": 0.85, "vel": 0.7, "cad": 0.85, "minimo": 7, "vidas": 3, "apuntadas": 9.0, "fuerza": 1.7, "jefe": 7.7},
	"duro": {"dens": 1.1, "vel": 1.1, "cad": 1.2, "minimo": 9, "vidas": 2, "apuntadas": 40.0, "fuerza": 1.15, "jefe": 12.0},
}

var config: Dictionary = {}          # {naves: [..], disps: [..], dificultad, nivel}
var jugadores: Array = []
var enemigos: Array = []
var items: Array = []                # {tipo, sub, pos, vel, t, nodo}
var balas: Balas
var rayos: Rayos
var efectos: Efectos
var particulas: Particulas
var fondo: Fondo
var hud
var nivel: Dictionary = {}
var num := 1
var dificultad := "normal"
var dens := 1.0
var dens_extra := 1.0
var fuerza := 1.0
var _t_jefe0 := 0.0
var t_jefe := 0.0                    # lo que tardó en caer el jefe del nivel                    # daño del jugador según dificultad
var _apuntadas := 0.0                # balas apuntadas recientes (tope por segundo)
var _lento_t := 0.0                  # cámara lenta breve (jefe muerto, bomba)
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
# medidas de densidad (para --auto) y relleno de oleadas
var max_vacio := 0.0                 # máximo de segundos sin enemigos en pantalla en las oleadas
var _vacio_t := 0.0
var _suma_balas := 0.0
var _cuadros := 0
var _pool_relleno: Array = []
var _relleno_cd := 0.0
var _ultimo_relleno := ""
# peligros de escenario
var _nubes: Array = []               # {pos, vel, nodo}
var _peligro_t := 0.0
var viento := 0.0
var _viento_t := 0.0
var _viento_aviso := 0.0
var _viento_dir := 1.0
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
	# el campo ocupa toda la ventana: su ancho sale del aspecto de la pantalla
	if cfg.has("aspecto"):
		GR.fijar_campo(float(cfg["aspecto"]))
	elif cfg.get("campo_fijo", false):
		GR.fijar_campo(630.0 / 840.0)
	else:
		var vs := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1600, 900)
		GR.fijar_campo(vs.x / maxf(vs.y, 1.0))
	_armar_vista()
	for i in (cfg["naves"] as Array).size():
		var j := Jugador.new(self, i, cfg["naves"][i])
		j.asistido = dificultad == "asistido"
		j.vidas_max = int(DIFICULTAD[dificultad]["vidas"])
		j.vidas = j.vidas_max
		j.rango = clampi(int(cfg.get("rango", 0)), 0, Jugador.RANGO_MAX)
		var n: int = (cfg["naves"] as Array).size()
		j.pos = Vector2(GR.ANCHO * (i + 1) / (n + 1), 760)
		jugadores.append(j)
		j.crear_nodo(raiz_ent)
		# para probar y capturar: mejora ESCUDO y figuras ya tomadas de la vuelta
		for k in int(cfg.get("escudo_n", 0)):
			j.subir_mejora("escudo")
		j.colores.clear()
		for t in String(cfg.get("figuras", "")).split(",", false):
			if t in Jugador.MEJORAS:
				j.colores[t] = true
	cargar_nivel(int(cfg.get("nivel", 1)))
	if cfg.get("jefe", false):
		saltar_a_jefe()
	if cfg.has("vitrina"):
		_armar_vitrina()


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
	env.ambient_light_color = Color(0.3, 0.32, 0.42)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = calidad >= Datos.MEDIA
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	var sol := DirectionalLight3D.new()
	# luz clave cálida + contraluz de color que recorta la silueta contra el fondo
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.light_energy = 0.88
	sol.light_color = Color(1.0, 0.95, 0.88)
	mundo.add_child(sol)
	var rel := DirectionalLight3D.new()
	rel.rotation_degrees = Vector3(-20, 170, 0)
	rel.light_energy = 0.7
	rel.light_color = Color(0.45, 0.6, 1.0)
	mundo.add_child(rel)
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_PERSPECTIVE
	camara.keep_aspect = Camera3D.KEEP_HEIGHT
	camara.fov = GR.FOV
	camara.rotation_degrees = Vector3(-GR.PITCH, 0, 0)
	GR.a3d(Vector2.ZERO)
	camara.position = GR.cam_pos
	camara.near = 2.0
	camara.far = 600.0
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
	particulas = Particulas.new()
	particulas.cantidad = [0.6, 0.85, 1.0][calidad]
	mundo.add_child(particulas)
	efectos.part = particulas
	rayos = Rayos.new()
	rayos.part = particulas
	mundo.add_child(rayos)
	balas = Balas.new()
	balas.juego = self
	_tope_calidad = [1800, Balas.MAX_ENEMIGAS, Balas.MAX_ENEMIGAS][calidad]
	balas.tope_enemigas = _tope_calidad
	mundo.add_child(balas)
	tex_vista = TextureRect.new()
	tex_vista.texture = vista.get_texture()
	tex_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_vista.stretch_mode = TextureRect.STRETCH_SCALE
	tex_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_vista.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(tex_vista)
	hud = Hud.new()
	hud.juego = self
	add_child(hud)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_maquetar)
	_maquetar()


## Resolución de la vista 3D: el tamaño real en píxeles del campo en la ventana (nativa en ALTA,
## ~0.8 en MEDIA, ~0.6 en BAJA). Sin ventana, el tamaño lógico.
var escala_web := 1.0
var _web_t := 0.0
var _web_n := 0

## Solo navegador: cada segundo mira los cuadros y, si van lentos, dibuja el campo más chico.
func _ajustar_web(delta: float) -> void:
	_web_t += delta
	_web_n += 1
	if _web_t < 1.0:
		return
	var fps := _web_n / _web_t
	_web_t = 0.0
	_web_n = 0
	if fps < 52.0 and escala_web > 0.5:
		escala_web = maxf(0.5, escala_web - 0.15)
		if escala_web < 0.8:
			vista.msaa_3d = Viewport.MSAA_DISABLED
		vista.size = _tam_vista()


func _tam_vista() -> Vector2i:
	var k: float = [0.6, 0.8, 1.0][calidad]
	var r := rect_campo() if is_inside_tree() else Rect2(0, 0, GR.ANCHO, GR.ALTO)
	var px := r.size * VistaNativa.escala_pixeles(self) * k
	if OS.has_feature("web"):
		# en el navegador: tope de 900 líneas y una escala que baja sola si no llega a 60 cuadros
		px *= minf(1.0, 900.0 / maxf(px.y, 1.0)) * escala_web
	return Vector2i(maxi(64, int(px.x)), maxi(64, int(px.y)))


## El campo llena la ventana (mismo aspecto); si la ventana cambia de forma a mitad de partida
## queda centrado sin deformarse.
func rect_campo() -> Rect2:
	var s := size
	if s.x <= 0 or s.y <= 0:
		s = Vector2(1600, 900)
	var alto := s.y
	var ancho := alto * GR.ANCHO / GR.ALTO
	if ancho > s.x:
		ancho = s.x
		alto = ancho * GR.ALTO / GR.ANCHO
	return Rect2((s.x - ancho) * 0.5, (s.y - alto) * 0.5, ancho, alto)


func _maquetar() -> void:
	if tex_vista == null:
		return
	var r := rect_campo()
	tex_vista.position = r.position
	tex_vista.size = r.size
	if vista != null:
		vista.size = _tam_vista()
	if hud != null:
		hud.maquetar()


# ================================================================ nivel

func cargar_nivel(n: int) -> void:
	num = clampi(n, 1, Niveles.TOTAL)
	var raza_j1: String = (jugadores[0] as Jugador).raza if not jugadores.is_empty() else "imperio"
	nivel = Niveles.nivel(num, raza_j1)
	var d: Dictionary = DIFICULTAD[dificultad]
	var curva := float(num - 1) / float(Niveles.TOTAL - 1)
	dens = float(d["dens"]) * lerpf(0.9, 1.45, curva)
	vel_k = float(d["vel"]) * lerpf(0.9, 1.2, curva)
	cad_k = float(d["cad"]) * lerpf(0.9, 1.45, curva)
	hp_k = lerpf(0.75, 1.5, curva)
	if dificultad == "asistido":
		dens = float(d["dens"]) * lerpf(0.9, 1.1, curva)
		cad_k = float(d["cad"]) * lerpf(0.9, 1.1, curva)
	balas.vel_mult = vel_k
	curvas = dificultad == "duro"
	ataques.clear()
	_respiro_hasta = 0.0
	_grupo_cd.clear()
	fuerza = float(d["fuerza"])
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
	particulas.vaciar()
	estado = "oleadas"
	t_nivel = 0.0
	_ev_i = 0
	_en_espera.clear()
	inter_hecho = false
	jefe_actual = null
	jefe_inter = null
	bajas_nivel = 0
	roces_nivel = 0
	_cola_reanimar.clear()
	for j in jugadores:
		j.roces = 0
		j.injertos_tomados = 0
		j.golpes_nivel = 0
		j.bombas_nivel = 0
		j.cadena_max = 0
	max_vacio = 0.0
	_vacio_t = 0.0
	_suma_balas = 0.0
	_cuadros = 0
	_relleno_cd = 0.0
	_pool_relleno.clear()
	for ev in nivel["eventos"]:
		var info: Dictionary = Catalogo.ENEMIGOS.get(ev["e"], {})
		if not info.is_empty() and String(info.get("clase", "nave")) == "nave" and not info.get("unico", false) and not _pool_relleno.has(ev["e"]):
			_pool_relleno.append(ev["e"])
	for nb in _nubes:
		if is_instance_valid(nb["nodo"]):
			nb["nodo"].queue_free()
	_nubes.clear()
	_peligro_t = 3.0
	viento = 0.0
	_viento_t = 0.0
	_viento_aviso = 0.0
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
	if OS.has_feature("web") and vista != null and not pausado and t_total > 2.0:
		_ajustar_web(delta)
	if stats:
		_fps_t += delta


func paso(dt: float) -> void:
	if _impacto > 0.0:
		_impacto -= dt
		return
	if _lento_t > 0.0:
		_lento_t -= dt
		dt *= 0.4
	_apuntadas = maxf(0.0, _apuntadas - dt * float(DIFICULTAD[dificultad]["apuntadas"]))
	_turno = maxf(0.0, _turno - dt)
	balas.tope_enemigas = _tope_calidad        # el tope de ataques lo pone el director, sin recortar
	t_total += dt
	if estado == "final":
		fondo.paso(dt, Enemigo.SCROLL * (1.0 + final_t * 1.5))
		_paso_final(dt)
		efectos.paso(dt)
		particulas.paso(dt)
		return
	fondo.paso(dt, Enemigo.SCROLL)
	var vit := String(config.get("vitrina", ""))
	if vit == "":
		# director del nivel
		if jefe_inter == null or jefe_inter.muerto:
			if estado == "oleadas":
				t_nivel += dt
		_director(dt)
		_medir_y_rellenar(dt)
		_peligros(dt)
	# jugadores
	for j in jugadores:
		var ent: Dictionary
		if vit != "":
			var bt := float(config.get("bomba_t", -1.0))
			var mvx := sin(t_total * 0.7) * 0.15 if not config.get("barrer", false) else signf(sin(t_total * 1.6))
			if config.get("esquivar", false):
				mvx = 0.3 * (1.0 if int(t_total / 0.9) % 2 == 0 else -1.0)
			var fuego_v := bool(config.get("fuego", true))
			if config.get("ciclo_carga", false):
				fuego_v = fmod(t_total, 2.4) < 1.6       # mantiene 1.6 s (carga llena) y suelta
				mvx = 0.0
			ent = {"mover": Vector2(mvx, 0.0), "disparo": fuego_v,
				"esquiva": bool(config.get("esquivar", false)) and fmod(t_total, 0.9) < 0.05,
				"foco": bool(config.get("foco", false)), "furia": bt >= 0.0 and t_total >= bt and t_total < bt + 0.1}
		elif bot != null:
			ent = bot.decidir(self, j)
		else:
			ent = Entrada.leer(config["disps"][j.idx], jugadores.size() == 1)
		if viento != 0.0:
			ent["delta"] = Vector2(viento * dt * 0.55, 0)
		j.paso(dt, ent)
	_guion(dt)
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
		if float(c["t"]) <= 0.0 and comunes_en_pantalla() >= MAX_COMUNES:
			_cola_reanimar.remove_at(k)          # no hay sitio: el despojo no se levanta
			continue
		if float(c["t"]) <= 0.0:
			var pr: Vector2 = c["pos"]
			pr.y = minf(pr.y, GR.ALTO * 0.55)       # nunca encima del jugador ni del HUD
			var dsp := Enemigo.crear(self, "despojo", pr, {"tipo": "baja", "v": 70}, false, hp_k)
			dsp.reanimable = false
			_agregar(dsp)
			efectos.corrosion(Vector2((c["pos"] as Vector2).x, minf((c["pos"] as Vector2).y, GR.ALTO * 0.55)), 50.0)
			_cola_reanimar.remove_at(k)
			continue
		k += 1
	# rayos: siguen a su dueño
	for r in rayos.lista:
		if r.has("sigue_j"):
			var jj: Jugador = r["sigue_j"]
			r["o"] = jj.pos + (r["off"] as Vector2)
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
	particulas.paso(dt)
	_paso_vfx(dt)
	_sacudida = maxf(0.0, _sacudida - dt * 25.0)
	# todos fuera
	var vivos := 0
	for j in jugadores:
		if j.vivo:
			vivos += 1
	if vivos == 0 and estado != "fin" and estado != "final":
		estado = "perdida"
		sin_vidas.emit()


## Guion para capturas (--completar=S: junta la figura que falta en el segundo S; --golpes=S1,S2:
## un golpe al jugador 1 en esos segundos, aunque sea --invencible)
var _guion_hecho := {}


func _guion(dt: float) -> void:
	if jugadores.is_empty():
		return
	var j: Jugador = jugadores[0]
	var tc := float(config.get("completar_t", -1.0))
	if tc >= 0.0 and t_total >= tc and not _guion_hecho.has("completar"):
		_guion_hecho["completar"] = true
		var faltan := figuras_que_faltan(j)
		for t in faltan:
			j.subir_mejora(t)
	var golpes := String(config.get("golpes_t", ""))
	if golpes != "":
		for s in golpes.split(",", false):
			if t_total >= float(s) and t_total - dt < float(s):
				var inv := invencible
				invencible = false
				j.invul = 0.0
				j.esquiva_t = 0.0
				_golpe(j, 18.0)
				invencible = inv


func _director(dt: float) -> void:
	var evs: Array = nivel["eventos"]
	match estado:
		"oleadas":
			var k_e := 0
			while k_e < _en_espera.size():
				if float(_en_espera[k_e]["t"]) <= t_nivel:
					var ev_e: Dictionary = _en_espera[k_e]
					_en_espera.remove_at(k_e)
					_lanzar_evento(ev_e)
				else:
					k_e += 1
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
				_t_jefe0 = t_total
				jefe_actual = Enemigo.crear_jefe(self, nivel["jefe"]["clave"], nivel["jefe"]["fac"], int(nivel["acto"]))
				_escalar_jefe(jefe_actual)
				_agregar(jefe_actual)
		"fin":
			_fin_t -= dt
			if _fin_t <= 0.0:
				estado = "terminado"
				dar_medallas()
				nivel_terminado.emit(resumen())


## Vida extra por tipo de jefe (medido con el bot medio: jefe del nivel 1 en ~30-50 s)
const VIDA_JEFE := {"plataforma": 2.5, "titan": 1.25}


func _escalar_jefe(e: Enemigo) -> void:
	var k := lerpf(0.7, 1.6, float(num - 1) / 11.0) * float(DIFICULTAD[dificultad]["jefe"]) * float(VIDA_JEFE.get(e.clave, 1.0))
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
	# nunca más de 9 comunes a la vez: la formación entra recortada (o espera)
	var comunes := comunes_en_pantalla()
	if String(info.get("clase", "nave")) != "roca":
		n = mini(n, MAX_COMUNES - comunes)
		if n <= 0:
			var ev2 := ev.duplicate()
			ev2["t"] = t_nivel + 1.0
			_en_espera.append(ev2)
			return
	_grupo_id += 1
	var form: String = ev["form"]
	var sep := float(ev.get("sep", 60.0)) * 1.7      # enemigos más grandes: formaciones más abiertas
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
		p.x = clampf(p.x, -300.0, GR.ANCHO + 300.0) if String(m.get("tipo", "")) in ["arco", "cruza"] else clampf(p.x, 50.0, GR.ANCHO - 50.0)
		var e := Enemigo.crear(self, clave, p, m, bool(ev.get("elite", false)) and i == 0, hp_k)
		e.grupo = _grupo_id
		_agregar(e)


const MAX_COMUNES := 9
var _en_espera: Array = []           # formaciones que esperan a que haya sitio


func comunes_en_pantalla() -> int:
	var n := 0
	for e in enemigos:
		if not e.jefe and not e.muerto and not e.fuera and e.clase() != "roca" and e.pos.y < GR.ALTO + 40.0:
			n += 1
	return n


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
					_golpe(j, DANO_RAYO)
		elif float(r["dps"]) > 0.0:
			if r.get("primero", false):
				_rayo_primero(r, dt)
			else:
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
	for g in res[0]:
		# bala chica ~15-20, grande o espina ~25-30
		_golpe(jugadores[int(g[0])], lerpf(16.0, 28.0, clampf((float(g[1]) - 5.0) / 8.0, 0.0, 1.0)))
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
			if not e.jefe and e.clase() in ["nave", "roca"] and e.toca(j.pos, j.hitbox()):
				_golpe(j, DANO_RAYO)
				break


func _pegar(q: Vector2, radio: float, dano: float, dueno: int, corr: float, col := Color(1, 0.8, 0.4)) -> bool:
	var c := clampi(int(q.x / (GR.ANCHO / COLS)), 0, COLS - 1)
	for e in _cols[c]:
		if e.toca(q, radio):
			e.recibir(dano * fuerza * (_k_jefe(dueno) if e.jefe else 1.0), q, dueno, corr)
			var marchito: bool = dueno >= 0 and dueno < jugadores.size() and (jugadores[dueno] as Jugador).raza == "marchitos"
			if dibujar and marchito and randf() < 0.35:
				# disparo marchito: bocanada de gas violeta mate (sin núcleo claro) y una astilla de hueso
				efectos.gas(q, clampf(18.0 + dano * 2.0, 18.0, 40.0), Color(0.26, 0.1, 0.4), Color(0.6, 0.26, 1.0), 0.15, 0.4, Vector2(randf_range(-20, 20), -15), 0.8, 1.3, 0.5)
				if particulas != null:
					particulas.chispa(q, Vector2.from_angle(randf_range(0.3, 2.8)) * randf_range(160, 300), 8.0, Color(0.92, 0.86, 0.72) * 0.6, 0.22)
			elif dibujar and not marchito and particulas != null and randf() < 0.6:
				# impacto: gas y chispas del color del arma, más fuerte con más daño
				particulas.impacto(q, Color(col, 1.0), clampf(0.6 + dano * 0.12, 0.6, 1.8), Vector2(0, 1))
			if randf() < 0.25:
				Sfx.play("impacto")
			return true
	return false


func _rayo_contra(r: Dictionary, e: Enemigo, dt: float) -> void:
	if e.muerto or e.muriendo >= 0.0 or (e.jefe and e.invul > 50.0):
		return
	var dano := float(r["dps"]) * dt * fuerza * (_k_jefe(int(r["dueno"])) if e.jefe else 1.0)
	if e.jefe and r.has("jefe_frac"):
		if Rayos.distancia(r, e.pos) < e.r + float(r["ancho"]) * 2.2:
			e.golpe_bomba(float(r["jefe_frac"]) * dt)
		return
	var ancho := float(r["ancho"])
	for pz in e.piezas:
		if pz["viva"]:
			var pp: Vector2 = e.pos + (pz["off"] as Vector2)
			if Rayos.distancia(r, pp) < float(pz["r"]) + ancho:
				e.recibir(dano, pp, int(r["dueno"]), float(r.get("corr", 0.0)) * dt * 2.0)
				return
	if Rayos.distancia(r, e.pos) < e.r + ancho:
		e.recibir(dano, e.pos, int(r["dueno"]), float(r.get("corr", 0.0)) * dt * 2.0)
		# el rayo se corta en el blanco (el más cercano a la boca) y quema
		var dd: float = maxf(0.0, (e.pos - (r["o"] as Vector2)).dot(Vector2.from_angle(r["ang"])) - e.r * 0.6)
		if not r.has("golpe_t") or rayos.reloj - float(r["golpe_t"]) > 0.03 or dd < float(r["golpe_d"]):
			r["golpe_t"] = rayos.reloj
			r["golpe_d"] = dd
		if dibujar and randf() < 0.35:
			var pc: Vector2 = (r["o"] as Vector2) + Vector2.from_angle(r["ang"]) * dd
			particulas.chispa(pc, Vector2.from_angle(float(r["ang"]) + PI + randf_range(-1.2, 1.2)) * randf_range(200, 380), randf_range(10, 20), r["color"], 0.18)


## Rayo que solo pega a la primera unidad (cuerpo o pieza) que cruza. Deja en el rayo `blanco`
## (Enemigo o null), `blanco_pz` (índice de la pieza, -1 = cuerpo) y `blanco_p` (punto de contacto),
## para que su dueño cuente cuánto tiempo lleva pegado (Osario).
func _rayo_primero(r: Dictionary, dt: float) -> void:
	var o: Vector2 = r["o"]
	var f := Vector2.from_angle(r["ang"])
	var ancho := float(r["ancho"])
	var mejor: Enemigo = null
	var mejor_pz := -1
	var mejor_d := INF
	var mejor_p := Vector2.ZERO
	for e in enemigos:
		if e.muerto or e.muriendo >= 0.0 or (e.jefe and e.invul > 50.0):
			continue
		for k in e.piezas.size():
			var pz: Dictionary = e.piezas[k]
			if pz["viva"]:
				var pp: Vector2 = e.pos + (pz["off"] as Vector2)
				var d := (pp - o).dot(f)
				if d > -float(pz["r"]) and d < mejor_d and Rayos.distancia(r, pp) < float(pz["r"]) + ancho:
					mejor = e; mejor_pz = k; mejor_d = d; mejor_p = pp
		var d2: float = (e.pos - o).dot(f)
		if d2 > -e.r and d2 < mejor_d and Rayos.distancia(r, e.pos) < e.r + ancho:
			mejor = e; mejor_pz = -1; mejor_d = d2; mejor_p = e.pos
	r["blanco"] = mejor
	r["blanco_pz"] = mejor_pz
	if mejor == null:
		return
	r["blanco_p"] = mejor_p
	var dano := float(r["dps"]) * dt * fuerza * (_k_jefe(int(r["dueno"])) if mejor.jefe else 1.0)
	mejor.recibir(dano, mejor_p, int(r["dueno"]), float(r.get("corr", 0.0)) * dt * 2.0)
	r["golpe_t"] = rayos.reloj
	r["golpe_d"] = maxf(0.0, mejor_d - (mejor.r if mejor_pz < 0 else float(mejor.piezas[mejor_pz]["r"])) * 0.6)


## Daño contra jefes por nave: empareja cuánto tarda cada nave en tumbar un jefe
func _k_jefe(dueno: int) -> float:
	if dueno < 0 or dueno >= jugadores.size():
		return 1.0
	return float(Jugador.NAVES[(jugadores[dueno] as Jugador).nave].get("k_jefe", 1.0))


const DANO_RAYO := 40.0          # rayo o choque de cuerpo


func _golpe(j: Jugador, dano := 18.0) -> void:
	var res := j.golpear(dano)
	if res == "nada":
		return
	vibrar(j, 0.8 if res in ["vida", "fuera"] else 0.4, 0.3)
	if res in ["vida", "fuera"]:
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
	# botín: los asteroides se rompen en fichas; el resto suelta mejoras
	if e.clave == "asteroide":
		for k in 10:
			balas.ficha(e.pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)))
		return
	# los grandes sueltan reparación (+25 de casco)
	var rep_vivas := 0
	for it2 in items:
		if it2["tipo"] == "reparacion":
			rep_vivas += 1
	if grande and not e.jefe and rep_vivas < 2 and randf() < 0.35:
		_soltar("reparacion", e.pos + Vector2(-20, 0))
	if e.elite:
		_soltar("injerto", e.pos, e.tipo_injerto())
		_soltar("mejora", e.pos + Vector2(20, 0), _mejora_al_azar())
	elif randf() < 0.01 or _desde_nucleo >= 80:
		_soltar("mejora", e.pos, _mejora_al_azar())
	# Marchitos: a veces se levantan
	if e.fac == "marchitos" and e.reanimable and e.clave != "despojo" and randf() < 0.25:
		_cola_reanimar.append({"pos": Vector2(e.pos.x, minf(e.pos.y, GR.ALTO * 0.55)), "t": 0.9})


func pieza_destruida(e: Enemigo, pz: Dictionary, dueno: int) -> void:
	var p: Vector2 = e.pos + (pz["off"] as Vector2)
	efectos.explosion(p, float(pz["r"]) * 3.0, e.fac, true)
	Sfx.play("boom_grande")
	sacudir(6.0)
	if dueno >= 0 and dueno < jugadores.size():
		jugadores[dueno].sumar(5000)
	_soltar("mejora", p, _mejora_al_azar())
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
		_soltar("mejora", e.pos, _mejora_al_azar())
		_soltar("injerto", e.pos + Vector2(30, 0), e.tipo_injerto())
		var caidos := jugadores.filter(func(x) -> bool: return not x.vivo)
		if not caidos.is_empty() and jugadores.size() > 1:
			_soltar("chispa", e.pos + Vector2(-30, 0))
		jefe_inter = null
	elif e == jefe_actual:
		t_jefe = t_total - _t_jefe0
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
	n = mini(n, MAX_COMUNES - comunes_en_pantalla())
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


## Cuántas balas apuntadas al jugador se pueden disparar ahora (tope por segundo según dificultad)
## Tope de balas enemigas en pantalla (NORMAL: nivel 1 ~60, nivel 4 ~110, Titán ~140): se baja
## el fuego simultáneo, no la acción.
const TOPE_FUEGO_K := {"asistido": 0.7, "normal": 1.0, "duro": 1.6}
var _tope_calidad := Balas.MAX_ENEMIGAS
var _turno := 0.0


# ---------------------------------------------------------------- director de ataques
# Los enemigos piden permiso para atacar. Un ataque vivo cuenta hasta que su frente baja el 60 %
# del alto; uno nuevo no empieza hasta que el anterior bajó el 35 % y pasó el respiro de ~1 s.
# El tope de balas impide EMPEZAR un ataque; nunca lo recorta a medias.
var curvas := false                  # solo DURO: balas con curva
var ataques: Array = []              # {t0, fuego, fin, t35, n, jefe}
var _respiro_hasta := 0.0
var _grupo_cd := {}                  # formación → instante desde el que puede volver a atacar
var _grupo_id := 0
const RESPIRO := 1.0


func max_ataques() -> int:
	if dificultad == "asistido" or num <= 2:
		return 1
	if dificultad == "duro":
		return 3
	return 2


## Balas enemigas en pantalla como máximo (NORMAL: niveles 1–2 → 20, 3–4 → 30, 5–8 → 40,
## 9–12 → 50; jefes 45)
func tope_balas() -> int:
	var base := 20 if num <= 2 else (30 if num <= 4 else (40 if num <= 8 else 50))
	if jefe_actual != null and is_instance_valid(jefe_actual) and not jefe_actual.muerto:
		base = 45
	return int(base * {"asistido": 0.8, "normal": 1.0, "duro": 1.6}.get(dificultad, 1.0))


func ataques_vivos() -> int:
	var n := 0
	for a in ataques:
		if float(a["fin"]) > t_total:
			n += 1
	return n


## ¿Puede empezar un ataque de `n` balas a velocidad `v` (px/s, antes de vel_mult) con `aviso` s?
## Si sí, queda registrado. `dur` > 0 para rayos (su vida en vez del recorrido).
func pedir_ataque(n: int, v: float, aviso: float, dur := 0.0, grupo := -1) -> bool:
	var i := 0
	while i < ataques.size():
		if float(ataques[i]["fin"]) <= t_total:
			ataques.remove_at(i)
		else:
			i += 1
	if t_total < _respiro_hasta or ataques.size() >= max_ataques():
		return false
	if not ataques.is_empty() and t_total < float(ataques[ataques.size() - 1]["t35"]):
		return false
	if grupo >= 0 and t_total < float(_grupo_cd.get(grupo, 0.0)):
		return false
	var pendientes := 0
	for a in ataques:
		if float(a["fuego"]) > t_total:
			pendientes += int(a["n"])
	if balas.ene.n + pendientes + n > tope_balas():
		return false
	var ve := maxf(v * balas.vel_mult, 40.0)
	var fuego := t_total + aviso
	var recorrido := (dur + 0.3) if dur > 0.0 else GR.ALTO * 0.6 / ve
	var t35 := (dur * 0.5) if dur > 0.0 else GR.ALTO * 0.35 / ve
	ataques.append({"t0": t_total, "fuego": fuego, "fin": fuego + recorrido, "t35": fuego + t35, "n": n})
	_respiro_hasta = fuego + RESPIRO
	if grupo >= 0:
		_grupo_cd[grupo] = fuego + 2.5
	return true


func tope_fuego() -> int:
	var base := lerpf(60.0, 110.0, clampf((num - 1) / 3.0, 0.0, 1.0)) + maxf(0.0, num - 4.0) * 4.0
	if jefe_actual != null and is_instance_valid(jefe_actual) and jefe_actual.titan():
		base = 140.0
	return int(base * float(TOPE_FUEGO_K.get(dificultad, 1.0)))


## Turnos entre enemigos comunes: cada disparo ocupa ~0.12 s (NORMAL) antes del siguiente
func pedir_turno() -> bool:
	if _turno > 0.0:
		return false
	_turno = {"asistido": 0.2, "normal": 0.12, "duro": 0.05}.get(dificultad, 0.12)
	return true


func cupo_apuntado(n: int) -> int:
	var tope := float(DIFICULTAD[dificultad]["apuntadas"]) * 1.2
	var libre := int(tope - _apuntadas)
	var m := clampi(n, 0, maxi(libre, 0))
	_apuntadas += m
	return m


func camara_lenta(t: float) -> void:
	_lento_t = maxf(_lento_t, t)


func vibrar(j: Jugador, fuerte: float, t: float) -> void:
	var d: String = (config.get("disps", []) as Array)[j.idx] if j.idx < (config.get("disps", []) as Array).size() else ""
	var pads: Array = []
	if d.begins_with("pad:"):
		pads.append(int(d.substr(4)))
	elif jugadores.size() == 1 and 0 in Input.get_connected_joypads():
		pads.append(0)
	for p in pads:
		Input.start_joy_vibration(p, fuerte * 0.6, fuerte, t)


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

func _soltar(tipo: String, p: Vector2, sub := "", forzar := false) -> void:
	if tipo == "nucleo":
		tipo = "mejora"
		sub = "arma"
	# nunca más de 2 fichas a la vez en pantalla (las que se caen al perder una vida sí entran)
	if not forzar:
		var fichas := 0
		for o2 in items:
			if not o2.get("flota", false):
				fichas += 1
		if fichas >= 2:
			return
	if tipo == "mejora":
		_desde_nucleo = 0
	var it := {"tipo": tipo, "sub": sub, "pos": p, "vel": Vector2(randf_range(-40, 40), -90), "t": 0.0, "nodo": null}
	# fichas que caen juntas se separan para no verse como una mancha
	for o in items:
		if (o["pos"] as Vector2).distance_to(it["pos"]) < 60.0:
			it["pos"] = (it["pos"] as Vector2) + Vector2(70.0 * (1.0 if randf() < 0.5 else -1.0), 0)
	if raiz_ent != null:
		var raiz := _nodo_item(tipo, sub)
		raiz_ent.add_child(raiz)
		it["nodo"] = raiz
	items.append(it)


## Malla de una ficha según su tipo (ARMA punta, APOYO trío, ESCUDO aro, BOMBA esfera...)
func _nodo_item(tipo: String, sub: String) -> Node3D:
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
	elif tipo == "reparacion":
		# cruz blanca con tinte menta (APOYO es un trío verde: la cruz no se confunde con él)
		c = Color(0.85, 1.0, 0.9)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.9, 0.3, 0.3)
		mi.mesh = bx
		var m3 := MeshInstance3D.new()
		var bx2 := BoxMesh.new()
		bx2.size = Vector3(0.3, 0.3, 0.9)
		m3.mesh = bx2
		m3.material_override = Modelos._mat(c, 0.0, 1.0, 1.6)
		mi.add_child(m3)
	elif tipo == "mejora":
		# forma y color por tipo: ARMA punta, APOYO trío, ESCUDO aro, BOMBA esfera
		c = Jugador.MEJORA_COLOR.get(sub, Color.WHITE)
		match sub:
			"arma":
				var pr := PrismMesh.new()
				pr.size = Vector3(0.9, 1.0, 0.4)
				mi.mesh = pr
			"apoyo":
				var es := SphereMesh.new()
				es.radius = 0.24
				es.height = 0.48
				mi.mesh = es
				for k in 2:
					var m2 := MeshInstance3D.new()
					m2.mesh = es
					m2.position = Vector3(0.42 * (1 if k == 0 else -1), 0, 0.3)
					m2.material_override = Modelos._mat(c, 0.0, 1.0, 1.6)
					mi.add_child(m2)
			"escudo":
				var to := TorusMesh.new()
				to.inner_radius = 0.32
				to.outer_radius = 0.5
				mi.mesh = to
			"bomba":
				var sb := SphereMesh.new()
				sb.radius = 0.42
				sb.height = 0.84
				mi.mesh = sb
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
	halo.scale = Vector3.ONE * (1.4 if tipo == "mejora" else 1.7)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(halo)
	return raiz


func _paso_items(dt: float) -> void:
	var i := 0
	while i < items.size():
		var it: Dictionary = items[i]
		it["t"] = float(it["t"]) + dt
		var v: Vector2 = it["vel"]
		if it.get("flota", false):
			# mejora perdida: queda flotando un momento y se apaga
			v = Vector2.ZERO
			if float(it["t"]) > 4.5:
				if is_instance_valid(it["nodo"]):
					it["nodo"].queue_free()
				items.remove_at(i)
				continue
			if is_instance_valid(it["nodo"]) and float(it["t"]) > 3.0:
				(it["nodo"] as Node3D).visible = fmod(float(it["t"]), 0.2) < 0.12
		# la ficha de mejora rota cada ~1.5 s y baja despacio: el jugador elige cuál agarrar
		# esperando el momento. Solo ofrece las figuras que le faltan para esta vuelta al jugador más
		# cercano (con una sola que falte, se queda en ella).
		if it["tipo"] == "mejora" and not it.get("flota", false):
			var orden := figuras_que_faltan(_jugador_cerca(it["pos"]))
			var sub0 := String(it["sub"])
			var paso_t := int(float(it["t"]) / 1.5)
			if not (sub0 in orden):
				it["sub"] = orden[0]
			elif paso_t != int(it.get("paso", 0)):
				it["sub"] = orden[(orden.find(sub0) + 1) % orden.size()]
			it["paso"] = paso_t
			if String(it["sub"]) != sub0 and is_instance_valid(it["nodo"]):
				var pv: Vector3 = (it["nodo"] as Node3D).position
				it["nodo"].queue_free()
				var nn := _nodo_item("mejora", it["sub"])
				nn.position = pv
				raiz_ent.add_child(nn)
				it["nodo"] = nn
			if is_instance_valid(it["nodo"]):
				# se ve venir el cambio: parpadea el último cuarto de segundo
				var falta := 1.5 - fmod(float(it["t"]), 1.5)
				var enc := 0.0 if orden.size() <= 1 else clampf(1.0 - falta / 0.25, 0.0, 1.0)
				(it["nodo"] as Node3D).scale = Vector3.ONE * (1.0 - 0.35 * enc)
		v.y = minf(v.y + 140.0 * dt, 42.0 if it["tipo"] == "mejora" else 70.0)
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
		"mejora":
			j.subir_mejora(String(it["sub"]))
		"injerto":
			j.tomar_injerto(it["sub"])
		"reparacion":
			j.reparar(25.0)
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
	particulas.dibujar()
	if camara != null:
		camara.position = _cam_base + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * _sacudida * 0.03
	if hud != null:
		hud.actualizar()


func resumen() -> Dictionary:
	var r := {"nivel": num, "jugadores": []}
	for j in jugadores:
		r["jugadores"].append({"nave": j.nave, "raza": j.raza, "puntos": j.puntos, "roces": j.roces, "injertos": j.injertos_tomados, "vivo": j.vivo,
			"sin_golpe": j.golpes_nivel == 0, "sin_bomba": j.bombas_nivel == 0, "cadena": j.cadena_max})
	r["max_vacio"] = max_vacio
	r["t_jefe"] = t_jefe
	r["balas_media"] = _suma_balas / maxf(_cuadros, 1)
	return r


## Medallas al terminar el nivel: puntos extra por no recibir golpes y por no usar bomba.
func dar_medallas() -> void:
	for j in jugadores:
		if not j.vivo:
			continue
		if j.golpes_nivel == 0:
			j.puntos += 20000 * num
		if j.bombas_nivel == 0:
			j.puntos += 10000 * num


## Primera figura de una ficha: una de las que le faltan a un jugador para su vuelta
func _mejora_al_azar() -> String:
	var vivos := jugadores.filter(func(x) -> bool: return x.vivo)
	var orden := figuras_que_faltan(vivos[randi() % vivos.size()] if not vivos.is_empty() else null)
	return orden[randi() % orden.size()]


## Figuras que le faltan a `j` para completar la vuelta, en el orden ARMA, APOYO, ESCUDO, BOMBA
## (todas si no hay jugador o si la vuelta está vacía)
func figuras_que_faltan(j) -> Array:
	var out: Array = []
	for t in Jugador.MEJORAS:
		if j == null or not (j as Jugador).colores.has(t):
			out.append(t)
	return out if not out.is_empty() else Jugador.MEJORAS.duplicate()


func _jugador_cerca(p: Vector2):
	var mejor = null
	var bd := INF
	for j in jugadores:
		if j.vivo and j.pos.distance_squared_to(p) < bd:
			bd = j.pos.distance_squared_to(p)
			mejor = j
	return mejor


## Mejora que se cae al perder una vida: flota quieta unos segundos para recuperarla.
func soltar_mejora(tipo: String, p: Vector2) -> void:
	_soltar("mejora", Vector2(clampf(p.x, 30, GR.ANCHO - 30), clampf(p.y, 60, GR.ALTO - 60)), tipo, true)
	items[items.size() - 1]["flota"] = true


## Bomba: borra las balas enemigas (en fichas), daña todo en pantalla y deja gas de la raza.
func bomba(j: Jugador, kb: float) -> void:
	balas.cancelar()
	rayos.vaciar(true)
	var dano := 70.0 * kb
	for e in enemigos:
		if e.muerto or e.muriendo >= 0.0 or e.pos.y < -30.0:
			continue
		if e.jefe:
			# a un jefe la bomba le quita una parte fija de la fase: ~22 % (Imperio: 16 % al golpe y
			# el resto lo hace la columna de luz mientras dura)
			e.golpe_bomba(0.16 if j.raza == "imperio" else 0.22)
		else:
			e.recibir(dano, e.pos, j.idx, 0.0, true)
	var cs: Array = GR.COLOR[j.raza]
	var c0: Color = cs[0]
	var c1: Color = cs[1]
	var tonos: Array = Propulsor.TONOS[j.raza]
	# remolino de la raza: se abre desde la nave hasta cubrir la pantalla y se deshace
	var nb := int(j.mejoras["bomba"])
	var brazos: float = {"imperio": 6.0, "marchitos": 3.0, "brotes": 8.0}[j.raza]
	# Imperio: la columna de luz y su onda lateral lo dicen todo (sin disco que tape la nave)
	if j.raza != "imperio":
		_vfx_disco(j.pos, GR.ALTO * (0.9 + 0.12 * nb), tonos, brazos, 4.0 if j.raza != "marchitos" else 7.0, 1.8 + 0.2 * nb, 1.2)
	if nb >= 2 and j.raza != "imperio":
		_vfx_disco(j.pos, GR.ALTO * 0.55, tonos, brazos + 2.0, -5.0, 1.2, 0.9)
	for k in 16 + 4 * nb:
		var a := TAU * k / (16.0 + 4.0 * nb)
		if j.raza != "imperio":
			particulas.gas(j.pos + Vector2.from_angle(a) * 50.0, 70.0 * kb, c0, 0.9, Vector2.from_angle(a) * 520.0 * kb, 1.0, 2.0)
		if j.raza != "imperio" or k % 2 == 0:
			particulas.chispa(j.pos + Vector2.from_angle(a) * 60.0, Vector2.from_angle(a + randf() * 0.2) * randf_range(500, 900), 34.0, c0, 0.35)
	c1 = c1
	camara_lenta(0.5)
	vibrar(j, 1.0, 0.5)


# ================================================================ vitrinas (revisión de efectos)

func _armar_vitrina() -> void:
	for j in jugadores:
		for k in int(config.get("arma", 0)):
			j.subir_mejora("arma")
		for k in int(config.get("apoyo", 0)):
			j.subir_mejora("apoyo")
		j.pos = Vector2(GR.ANCHO * 0.5, 700)
		j.invul = 0.0
		j.casco = j.casco_max * float(config.get("casco", 100.0)) / 100.0
		j.casco_vis = minf(j.casco_max, j.casco + j.casco_max * 0.2)
	if String(config["vitrina"]) == "armas":
		# blancos que no mueren, para ver disparos, impactos y armas enemigas de cerca
		var fac: String = nivel["fac"]
		var P: Dictionary = Catalogo.PLANTEL[fac]
		var claves: Array = [P["dron"], P["pesada"], P["satelite"], P["torreta"], P["dron"]]
		for i in claves.size():
			var e := Enemigo.crear(self, claves[i], Vector2(GR.ANCHO * (0.18 + 0.16 * i), -40), {"tipo": "entra", "y": 170.0 + (i % 2) * 70.0, "espera": 9999.0, "v": 120.0}, false, 1.0)
			e.hpmax = 1e9
			e.hp = 1e9
			_agregar(e)
		estado = "vitrina"
	else:
		var fac2 := String(config.get("vitrina_fac", "imperio"))
		var jt := Enemigo.crear_jefe(self, "titan", fac2, 1)
		jt.pos.y = jt._y_meta - 40.0 if config.get("entrada", true) == false else jt.pos.y
		_agregar(jt)
		jefe_actual = jt
		estado = "jefe"
		_t_jefe0 = t_total
		var f := clampi(int(config.get("fase", 0)), 0, jt.fases.size() - 1)
		if f > 0:
			jt._empezar_fase(f)
			jt.fase = f
		for fi in jt.fases.size():
			jt.fases[fi]["hp"] = 1e9 if fi == f else float(jt.fases[fi]["hp"])
		jt.fase_hpmax = 1e9 * 1.0
		jt.fase_hp = jt.fase_hpmax * 0.6 if f > 0 else jt.fase_hpmax
		for fi in jt.fases.size():
			jt.fases[fi]["t"] = 9999.0


# ================================================================ efectos con malla propia

var _vfx: Array = []               # {nodo, t, vida, tipo}
static var _disco_mesh: PlaneMesh
static var _mat_remolino: ShaderMaterial


func _vfx_disco(p: Vector2, diametro_px: float, tonos: Array, brazos: float, torsion: float, vida: float, intensidad: float) -> void:
	if not dibujar:
		return
	if _disco_mesh == null:
		_disco_mesh = PlaneMesh.new()
		_disco_mesh.size = Vector2(1, 1)
		_mat_remolino = ShaderMaterial.new()
		_mat_remolino.shader = load("res://shaders/vfx_remolino.gdshader")
		_mat_remolino.render_priority = 2
	var mi := MeshInstance3D.new()
	mi.mesh = _disco_mesh
	mi.material_override = _mat_remolino
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = GR.a3d(p, 1.5)
	mi.scale = Vector3(diametro_px * GR.K, 1.0, diametro_px * GR.zs())
	mi.set_instance_shader_parameter("c1", tonos[0])
	mi.set_instance_shader_parameter("c2", tonos[1])
	mi.set_instance_shader_parameter("c3", tonos[2])
	mi.set_instance_shader_parameter("p", Vector4(0.0, brazos, torsion, intensidad))
	mundo.add_child(mi)
	_vfx.append({"nodo": mi, "t": 0.0, "vida": vida, "b": brazos, "tor": torsion, "int": intensidad})


func _paso_vfx(dt: float) -> void:
	var i := 0
	while i < _vfx.size():
		var v: Dictionary = _vfx[i]
		v["t"] = float(v["t"]) + dt
		var k := float(v["t"]) / float(v["vida"])
		if k >= 1.0:
			(v["nodo"] as Node).queue_free()
			_vfx.remove_at(i)
			continue
		(v["nodo"] as MeshInstance3D).set_instance_shader_parameter("p", Vector4(k, v["b"], v["tor"], v["int"]))
		i += 1


# ================================================================ densidad y peligros

func _medir_y_rellenar(dt: float) -> void:
	_suma_balas += balas.ene.n
	_cuadros += 1
	if estado != "oleadas" or t_nivel < 4.0 or t_nivel >= float(nivel["largo"]):
		_vacio_t = 0.0
		return
	var activos := 0
	for e in enemigos:
		if not e.jefe and e.clase() != "roca" and e.pos.y > -10.0 and e.pos.y < GR.ALTO and e.pos.x > -20.0 and e.pos.x < GR.ANCHO + 20.0:
			activos += 1
	if activos == 0 and (jefe_inter == null or jefe_inter.muerto):
		_vacio_t += dt
		max_vacio = maxf(max_vacio, _vacio_t)
	else:
		_vacio_t = 0.0
	# relleno: si la pantalla se queda floja, entra otra formación chica
	_relleno_cd -= dt
	var minimo := int(DIFICULTAD[dificultad]["minimo"])
	if jefe_inter != null and not jefe_inter.muerto:
		minimo = int(minimo / 2)
	minimo = mini(minimo, 6)
	if activos < minimo and _relleno_cd <= 0.0 and not _pool_relleno.is_empty():
		_relleno_cd = 1.1 if activos > 0 else 0.5
		# variedad: otra clase que la última, y la mitad de las veces entran por un lado
		var clave: String = _pool_relleno[randi() % _pool_relleno.size()]
		if clave == _ultimo_relleno and _pool_relleno.size() > 1:
			clave = _pool_relleno[(_pool_relleno.find(clave) + 1 + randi() % (_pool_relleno.size() - 1)) % _pool_relleno.size()]
		_ultimo_relleno = clave
		var lado := 1 if randf() < 0.5 else -1
		var forms := ["linea", "cuna", "v", "columna"]
		var movs := [{"tipo": "baja", "v": 95.0}, {"tipo": "seno", "v": 80.0, "amp": 90.0}, {"tipo": "arco", "lado": lado, "v": 170.0},
			{"tipo": "entra", "y": randf_range(120, 260), "espera": 4.0}, {"tipo": "cruza", "lado": lado, "y": randf_range(110, 300), "v": 130.0},
			{"tipo": "arco", "lado": -lado, "v": 190.0}]
		var mv: Dictionary = movs[randi() % movs.size()]
		_lanzar_evento({"e": clave, "n": 2 + randi() % 3, "form": forms[randi() % forms.size()], "x": randf_range(0.15, 0.85), "sep": 56.0,
			"mov": mv})


func _peligros(dt: float) -> void:
	var lista: Array = nivel.get("peligros", [])
	if lista.is_empty() or estado in ["fin", "terminado", "final"]:
		viento = 0.0
		return
	_peligro_t -= dt
	if _peligro_t <= 0.0:
		_peligro_t = randf_range(5.0, 8.0)
		var tipo: String = lista[randi() % lista.size()]
		match tipo:
			"asteroides":
				for k in 1 + randi() % 3:
					var a := Enemigo.crear(self, "asteroide", Vector2(randf_range(40, GR.ANCHO - 40), -40.0 - k * 70.0),
						{"tipo": "baja", "v": randf_range(60, 110)}, false, hp_k)
					_agregar(a)
			"gas":
				if _nubes.size() < 3:
					_nueva_nube()
			"tormenta":
				if _viento_t <= 0.0 and _viento_aviso <= 0.0:
					_viento_aviso = 1.6
					_viento_dir = -1.0 if randf() < 0.5 else 1.0
	# nubes de gas: tapan naves y fondo, nunca las balas (las balas se dibujan encima)
	var i := 0
	while i < _nubes.size():
		var nb: Dictionary = _nubes[i]
		nb["pos"] = (nb["pos"] as Vector2) + (nb["vel"] as Vector2) * dt
		if is_instance_valid(nb["nodo"]):
			(nb["nodo"] as Node3D).position = GR.a3d(nb["pos"], 5.0)
		if (nb["pos"] as Vector2).y > GR.ALTO + 200.0:
			if is_instance_valid(nb["nodo"]):
				nb["nodo"].queue_free()
			_nubes.remove_at(i)
			continue
		i += 1
	# tormenta: aviso con estelas de gas y luego viento lateral que empuja balas y naves
	if _viento_aviso > 0.0:
		_viento_aviso -= dt
		if randf() < 0.5:
			efectos.gas(Vector2(-20.0 if _viento_dir > 0 else GR.ANCHO + 20.0, randf_range(40, GR.ALTO - 40)), 50.0,
				Color(0.6, 0.65, 0.8, 0.5), Color(0.8, 0.85, 1.0), 0.0, 1.2, Vector2(_viento_dir * 420.0, 0), 2.0, 1.5, 0.35)
		if _viento_aviso <= 0.0:
			_viento_t = 4.5
	if _viento_t > 0.0:
		_viento_t -= dt
		viento = _viento_dir * 95.0 * minf(1.0, _viento_t)
		for b in balas.ene.n:
			balas.ene.pos[b].x += viento * dt
		if randf() < 0.6:
			efectos.gas(Vector2(-20.0 if _viento_dir > 0 else GR.ANCHO + 20.0, randf_range(40, GR.ALTO - 40)), 60.0,
				Color(0.55, 0.6, 0.78, 0.45), Color(0.8, 0.85, 1.0), 0.0, 1.4, Vector2(_viento_dir * 520.0, 0), 2.0, 1.6, 0.3)
	else:
		viento = 0.0


func _nueva_nube() -> void:
	var nb := {"pos": Vector2(randf_range(80, GR.ANCHO - 80), -180.0), "vel": Vector2(randf_range(-12, 12), randf_range(45, 70)), "nodo": null}
	if raiz_ent != null:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/nube_peligro.gdshader")
		mi.material_override = m
		var neb: Array = fondo.arte.get("neb", [Color(0.3, 0.1, 0.4), Color(0.1, 0.3, 0.5), Color(0.2, 0.2, 0.2)])
		mi.set_instance_shader_parameter("c_a", (neb[0] as Color) * 0.7)
		mi.set_instance_shader_parameter("c_b", (neb[1] as Color).lerp(neb[2], 0.3) * 0.9)
		mi.set_instance_shader_parameter("estado", Vector4(0.0, randf(), 0.0, 0.42))
		mi.scale = Vector3.ONE * randf_range(9.0, 13.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz_ent.add_child(mi)
		nb["nodo"] = mi
	_nubes.append(nb)



func continuar_partida() -> void:
	for j in jugadores:
		j.vivo = true
		j.vidas = j.vidas_max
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
