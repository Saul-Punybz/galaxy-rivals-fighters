class_name Enemigo
extends RefCounted
## Enemigo, edificio o jefe. Lógica en 2D (campo de 630 x 840) y un nodo 3D con su modelo.
## Los jefes tienen fases (vida y tiempo por fase, cancelación de balas al cambiar) y piezas
## destruibles con sus propias armas (baterías, torretas, monolitos, cristales).

const SCROLL := 42.0               # px/s que baja el fondo (lo fijo baja con él)

var juego
var clave := ""
var info: Dictionary
var fac := "imperio"
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var hp := 10.0
var hpmax := 10.0
var r := 14.0
var pts := 100
var elite := false
var armas: Array = []              # {w, cd, est, retardo}
var mov: Dictionary = {}
var t := 0.0
var muerto := false
var fuera := false                 # salió de la pantalla (sin puntos)
var entro := false
var nodo: Node3D
var modelo: Node3D
var _flash := 0.0
var _flash_cd := 0.0               # tiempo mínimo entre destellos de daño (jefes y grandes más largo)
var _overlay: ShaderMaterial
var propulsor: Propulsor
var _tam_vis := 1.0
var _retro := 0.0                  # retroceso al disparar fuerte (jefes)
var _humo_t := 0.0
var _ultimo_dano := -10.0
var corr: Array = []               # cargas de corrosión {t, dps, dueno}
var reanimable := true

# jefe
var jefe := false
var inter := false
var datos_jefe: Dictionary = {}
var fases: Array = []
var fase := 0
var fase_t := 0.0
var fase_hp := 0.0
var fase_hpmax := 0.0
var piezas: Array = []             # {off, hp, hpmax, r, armas, nodo, viva}
var invul := 0.0
var muriendo := -1.0
var nombre := ""
var _y_meta := 160.0
var _x0 := 315.0
var _giro_piezas := 0.0
var _mats_disolver: Array = []
# ataque legible (comunes): una sola forma por tipo, con permiso del director y aviso con dirección fija
var grupo := -1
var forma := ""
var _w_at: Dictionary = {}
var _aviso := -1.0
var _dir := Vector2.DOWN
var _obj := Vector2.ZERO
var _cd_at := 1.0
const AVISO := 0.5
const AVISO_JEFE := 0.6
const ATAQUE_JEFE := 1.2
# jefes: un patrón a la vez (sesión: aviso → ataque ~1,2 s → respiro); más largo y más seguido
# en cada fase
var _ses: Dictionary = {}
var _ses_i := 0
var _ses_cd := 1.0
# embestida anunciada (enemigos ligeros): se frena, marca su línea y cruza el campo por ella
const AVISO_EMB := 0.75
var _emb := ""                     # "" · "aviso" · "carga"
var _emb_t := 0.0
var _emb_dir := Vector2.DOWN
var _emb_v := 470.0
# quieto mientras su rayo avisa o está encendido (un rayo que se arrastra no se puede leer)
var _ancla := 0.0
var ataque: Dictionary = {}        # su ataque registrado en el director (se libera si muere antes)


static func crear(j, clave_: String, p: Vector2, mov_: Dictionary, elite_ := false, k_hp := 1.0) -> Enemigo:
	var e := Enemigo.new()
	e.juego = j
	e.clave = clave_
	e.info = Catalogo.ENEMIGOS[clave_]
	e.fac = e.info["fac"]
	e.pos = p
	e.mov = mov_
	e.elite = elite_
	e.hpmax = float(e.info["hp"]) * k_hp * (2.6 if elite_ else 1.0)
	e.hp = e.hpmax
	e.r = float(e.info["r"]) * (GR.ESC_R if String(e.info.get("clase", "nave")) != "roca" else 1.4)
	e.pts = int(e.info["pts"]) * (3 if elite_ else 1)
	for w in e.info["armas"]:
		e.armas.append({"w": w, "cd": float(w["cd"]) * randf_range(0.2, 0.6) + 0.25, "est": {}})
		if e._w_at.is_empty() and String(w["p"]) not in ["invocar", "reanimar"]:
			e._w_at = w
			e.forma = Patrones.forma_de(w)
			e._cd_at = float(w["cd"]) * randf_range(0.3, 0.7) + 0.4
	e._x0 = p.x
	return e


static func crear_jefe(j, clave_: String, fac_: String, acto: int) -> Enemigo:
	var e := Enemigo.new()
	e.juego = j
	e.jefe = true
	e.clave = clave_
	e.datos_jefe = Catalogo.jefe(clave_, fac_, acto)
	var d := e.datos_jefe
	e.inter = d.get("inter", false)
	e.fac = d["fac"]
	e.nombre = d["nombre"]
	e.r = float(d["r"])
	e.pts = int(d["pts"])
	e.fases = d["fases"]
	e._y_meta = float(d["y"])
	e.pos = Vector2(GR.ANCHO * 0.5, -float(d["tam"]) * 12.0 - 40.0)
	e._x0 = GR.ANCHO * 0.5
	e.reanimable = false
	e.invul = 99.0
	e._giro_piezas = float(d.get("giro_piezas", 0.0))
	for p in d.get("piezas", []):
		var pd: Dictionary = p
		var arms: Array = []
		for w in pd["armas"]:
			arms.append({"w": w, "cd": float(w["cd"]) * randf_range(0.5, 1.0) + 1.0, "est": {}})
		e.piezas.append({"off": pd["off"], "off0": pd["off"], "hp": float(pd["hp"]), "hpmax": float(pd["hp"]), "r": float(pd["r"]),
			"armas": arms, "nodo": null, "viva": true, "modelo": pd["modelo"], "tam": float(pd["tam"]), "flash": 0.0})
	e._empezar_fase(0)
	e.hpmax = 0.0
	for f in e.fases:
		e.hpmax += float(f["hp"])
	e.hp = e.hpmax
	return e


func _empezar_fase(i: int) -> void:
	fase = i
	fase_t = 0.0
	fase_hpmax = float(fases[i]["hp"])
	fase_hp = fase_hpmax
	armas.clear()
	for w in fases[i]["armas"]:
		armas.append({"w": w, "cd": float(w["cd"]) * 0.5 + 1.2, "est": {}})


func tiempo_fase() -> float:
	return float(fases[fase]["t"]) if jefe else 0.0


# ================================================================ visual

func crear_nodo(padre: Node3D) -> void:
	nodo = Node3D.new()
	padre.add_child(nodo)
	var mk: String = datos_jefe.get("modelo", "") if jefe else String(info["modelo"])
	var tam: float = float(datos_jefe.get("tam", 10.0)) if jefe else float(info["tam"])
	if jefe and not Modelos.existe(mk) and datos_jefe.has("alt"):
		mk = datos_jefe["alt"]
	if not jefe:
		tam *= GR.ESC_ENEMIGO if clase() != "roca" else 1.5
	_tam_vis = tam
	modelo = Modelos.instancia(mk, tam)
	modelo.rotation_degrees.y = 180.0 + float(datos_jefe.get("giro", 0.0)) if jefe else 180.0   # miran hacia abajo
	nodo.add_child(modelo)
	# capa encima del casco: contraluz de su color, destello de daño teñido, energía y grietas
	var cs: Array = GR.COLOR.get(fac, GR.COLOR["imperio"])
	_overlay = _capa_casco(cs[0], tam, 0.45 if jefe else 0.85)
	for m in Modelos.mallas(modelo):
		(m as MeshInstance3D).material_overlay = _overlay
	if titan():
		_overlay.set_shader_parameter("energia", 0.35)
	# motores en las toberas reales: naves y Titanes (los edificios no vuelan)
	if clase() == "nave" or titan():
		if titan():
			propulsor = Propulsor.crear(modelo, mk, tam, fac, 0.16, 0.03, 4)
		else:
			propulsor = Propulsor.crear(modelo, mk, tam, fac, 0.3, 0.06, 4)
	if elite:
		_marca_elite()
	for p in piezas:
		var pk: String = p["modelo"]
		if pk == "":
			pk = "monolito" if fac == "custodios" else "cristal"
		var pt: float = p["tam"] if float(p["tam"]) > 0.0 else (3.0 if pk == "monolito" else 2.6)
		var pn := Modelos.instancia(pk, pt)
		pn.rotation_degrees.y = 180.0
		nodo.get_parent().add_child(pn)
		p["nodo"] = pn
		var ov := _capa_casco(cs[0], pt, 0.6)
		for m in Modelos.mallas(pn):
			(m as MeshInstance3D).material_overlay = ov
		p["ov"] = ov
	actualizar_nodo()


static func _capa_casco(c: Color, tam: float, contra_k: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/casco_energia.gdshader")
	m.set_shader_parameter("contra", c)
	m.set_shader_parameter("contra_k", contra_k)
	m.set_shader_parameter("destello", c.lerp(Color.WHITE, 0.45))
	m.set_shader_parameter("tam", tam)
	m.set_shader_parameter("semilla", randf() * 10.0)
	return m


func titan() -> bool:
	return jefe and bool(datos_jefe.get("titan", false))


## Tope del destello de daño: pulso tenue, nunca tapa la textura
func _tope_flash() -> float:
	return 0.22 if (jefe or r > 40.0) else 0.4


func _pulso_flash() -> void:
	if _flash_cd > 0.0:
		return
	_flash = 1.0
	_flash_cd = 0.3 if (jefe or r > 40.0) else 0.1


func _marca_elite() -> void:
	# élite: halo de gas de su color bajo la nave y un rombo encendido encima (es lo que suelta el injerto)
	var c: Color = Jugador.INJERTO_COLOR[tipo_injerto()]
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	halo.mesh = q
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/gas_luz.gdshader")
	halo.material_override = hm
	halo.set_instance_shader_parameter("tinte", c)
	halo.set_instance_shader_parameter("estado", Vector4(0.15, randf(), 1, 0.32))
	halo.scale = Vector3.ONE * r * 1.6 * GR.K
	halo.position = Vector3(0, -0.5, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(halo)
	var rombo := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.28
	s.height = 0.8
	s.radial_segments = 4
	s.rings = 2
	rombo.mesh = s
	rombo.material_override = Modelos._mat(c, 0.0, 1.0, 3.0)
	rombo.position = Vector3(0, 1.6, -r * GR.K * 1.1)
	rombo.name = "Rombo"
	nodo.add_child(rombo)


func tipo_injerto() -> String:
	match fac:
		"imperio": return "solar"
		"marchitos": return "marchito"
		"brotes": return "brote"
		"custodios": return "jade"
	return "cristal"


func actualizar_nodo() -> void:
	if nodo == null:
		return
	nodo.position = GR.a3d(pos + Vector2(0, -_retro), 0.0)
	if not jefe and clase() == "nave":
		var inclin := clampf(vel.x / 300.0, -0.5, 0.5)
		modelo.rotation = Vector3(0, PI, -inclin)
	_overlay.set_shader_parameter("flash", _flash * _tope_flash())
	if jefe:
		_overlay.set_shader_parameter("centro", nodo.global_position if nodo.is_inside_tree() else nodo.position)
	if propulsor != null:
		var emp := 1.0 + clampf(vel.y / 160.0, -0.8, 1.0)
		if jefe and invul > 50.0:
			emp = 2.0
		propulsor.actualizar(emp, clampf(vel.x / 250.0, -1.0, 1.0), 0.6 if not jefe else 1.0)
	_avisos_armas()
	var rombo := nodo.get_node_or_null("Rombo")
	if rombo != null:
		rombo.rotation.y = t * 3.0
	for p in piezas:
		var pn: Node3D = p["nodo"]
		if pn == null:
			continue
		pn.visible = p["viva"]
		pn.position = GR.a3d(pos + (p["off"] as Vector2), 0.3)
		(p["ov"] as ShaderMaterial).set_shader_parameter("flash", float(p["flash"]) * 0.3)


## Anticipación: carga visible en la boca de cada arma antes de disparar
func _avisos_armas() -> void:
	var part: Particulas = juego.particulas if juego != null else null
	if part == null or muerto or (jefe and (invul > 0.0 or muriendo >= 0.0)) or (not jefe and not entro):
		return
	var c: Color = GR.COLOR.get(fac, GR.COLOR["imperio"])[0]
	# aviso legible: la boca se enciende y tres puntos marcan hacia dónde va a salir
	if not jefe:
		if _emb == "aviso":
			# la línea de la embestida: gas que se enciende desde la nave hacia donde va a cruzar
			var ke := 1.0 - _emb_t / AVISO_EMB
			part.marca(pos, (16.0 + r * 0.7) * (0.6 + 0.6 * ke), c, ke)
			for m in 6:
				var km := clampf(ke * 1.6 - m * 0.12, 0.0, 1.0)
				part.marca(pos + _emb_dir * (r + 20.0 + m * 34.0), 9.0 + 5.0 * km, c, km * (1.0 - m * 0.1))
			return
		if _aviso >= 0.0 and forma != "rayo":
			var k0 := 1.0 - _aviso / AVISO
			part.marca(pos, (14.0 + r * 0.6) * (0.5 + 0.7 * k0), c, k0)
			if forma not in ["anillo", "cruz"]:
				for m in 3:
					part.marca(pos + _dir * (r + 12.0 + m * 16.0), 7.0 + 4.0 * k0, c, k0 * (1.0 - m * 0.25))
		return
	if not _ses.is_empty() and float(_ses["aviso"]) > 0.0:
		var a_s: Dictionary = _ses["a"]
		var w_s: Dictionary = a_s["w"]
		var k1 := 1.0 - float(_ses["aviso"]) / AVISO_JEFE
		var o_s: Vector2 = _ses_origen()
		part.marca(o_s, (30.0 + r * 0.5) * (0.5 + 0.7 * k1), c, k1)
		var d_s: Vector2 = ((_ses["obj"] as Vector2) - o_s).normalized()
		if String(w_s["p"]) in ["apuntado", "seno", "rafaga", "laser"]:
			for m in 3:
				part.marca(o_s + d_s * (40.0 + m * 22.0), 10.0 + 5.0 * k1, c, k1 * (1.0 - m * 0.25))
		if titan():
			_carga_titan(part, w_s, o_s, k1, c)
	return
	var lista: Array = [[armas, Vector2.ZERO]]
	for p in piezas:
		if p["viva"]:
			lista.append([p["armas"], p["off"]])
	var ventana := 0.7 if jefe else 0.4
	for par in lista:
		for a in par[0]:
			var w: Dictionary = a["w"]
			if String(w["p"]) in ["invocar", "reanimar"]:
				continue
			var cd := float(a["cd"]) / maxf(float(juego.cad_k) * (1.3 if jefe else 1.0), 0.01)
			if cd < ventana:
				var k := 1.0 - cd / ventana
				var o: Vector2 = pos + (par[1] as Vector2) + (w.get("off", Vector2.ZERO) as Vector2)
				var tam := (30.0 + r * 0.5) if jefe else (14.0 + r * 0.6)
				part.marca(o, tam * (0.5 + 0.7 * k), c, k)
				if titan():
					_carga_titan(part, w, o, k, c)


## Carga de los Titanes: arcos entre los cañones del Cenit, costillar encendido en la Catacumba,
## cristales de la melena en la Ceiba
func _carga_titan(part: Particulas, w: Dictionary, o: Vector2, k: float, c: Color) -> void:
	match fac:
		"imperio":
			var dx := float(w.get("dx", 70.0))
			var a := o + Vector2(-dx, 0)
			var b := o + Vector2(dx, 0)
			if randf() < 0.6 * k:
				var t := randf()
				var p := a.lerp(b, t) + Vector2(0, sin(t * PI) * randf_range(-20, 20))
				part.chispa(p, Vector2(randf_range(-1, 1), randf_range(-0.3, 0.3)).normalized() * 300.0, 26.0 * k + 8.0, c.lerp(Color.WHITE, 0.4), 0.08)
			part.marca(a, 26.0 * k + 6.0, c, k)
			part.marca(b, 26.0 * k + 6.0, c, k)
		"marchitos":
			_overlay.set_shader_parameter("energia", 0.35 + 0.25 * fase + 0.9 * k)
		_:
			for lado in [-1.0, 1.0]:
				part.marca(pos + Vector2(lado * 120.0 * _esc_jefe(), 20.0), 30.0 * k + 8.0, c, k, Particulas.ESPORA)


func _esc_jefe() -> float:
	return float(datos_jefe.get("esc", 1.0))


func quitar_nodo() -> void:
	for p in piezas:
		if p["nodo"] != null and is_instance_valid(p["nodo"]):
			(p["nodo"] as Node).queue_free()
	if nodo != null and is_instance_valid(nodo):
		nodo.queue_free()


func clase() -> String:
	return String(info.get("clase", "nave")) if not jefe else "jefe"


# ================================================================ paso

func paso(dt: float) -> void:
	t += dt
	_flash = maxf(0.0, _flash - dt * 8.0)
	_flash_cd -= dt
	_retro = maxf(0.0, _retro - dt * 40.0)
	for p in piezas:
		p["flash"] = maxf(0.0, float(p["flash"]) - dt * 6.0)
	if propulsor != null and juego.dibujar and juego.particulas != null:
		propulsor.estela(juego.particulas, dt, 40.0 if titan() else 14.0, 1.0)
	if jefe:
		_paso_jefe(dt)
	else:
		_ancla = maxf(0.0, _ancla - dt)
		if _emb != "":
			_paso_embestida(dt)
		else:
			_mover(dt)
		if _emb == "" and pos.y > -10.0 and pos.y < GR.ALTO * 0.72 and pos.x > -10 and pos.x < GR.ANCHO + 10:
			entro = true
			_armas(dt, armas, pos)
		if fac == "brotes" and t - _ultimo_dano > 1.5 and hp < hpmax:
			hp = minf(hpmax, hp + hpmax * 0.05 * dt)       # los Brotes se curan si no los rematas
	_paso_corrosion(dt)


func _mover(dt: float) -> void:
	var tipo: String = mov.get("tipo", "baja")
	var v := float(mov.get("v", 120.0))
	match tipo:
		"baja":
			vel = Vector2(0, v)
		"fijo":
			vel = Vector2(0, SCROLL)
		"entra":
			var ym: float = mov.get("y_real", mov.get("y", 180.0))
			if not mov.has("_fase"):
				mov["_fase"] = 0
			match int(mov["_fase"]):
				0:
					vel = Vector2(0, maxf(40.0, (ym - pos.y) * 2.2))
					if pos.y >= ym - 3.0:
						mov["_fase"] = 1
						mov["_t"] = 0.0
				1:
					vel = vel * 0.9
					mov["_t"] = float(mov["_t"]) + dt
					if float(mov["_t"]) > float(mov.get("espera", 3.0)):
						mov["_fase"] = 2
				_:
					var lado := -1.0 if pos.x < GR.ANCHO * 0.5 else 1.0
					vel = vel.lerp(Vector2(lado * v * 0.6, v), clampf(dt * 2.0, 0.0, 1.0))
		"seno":
			vel = Vector2((cos(t * float(mov.get("frec", 1.0)) * TAU) * float(mov.get("amp", 60.0)) * float(mov.get("frec", 1.0)) * TAU), v)
		"arco":
			if t < dt * 1.5:
				var lado2 := float(mov.get("lado", 1))
				vel = Vector2(-lado2 * v, v * 0.25)
			# girar el rumbo hacia abajo
			var a := vel.angle()
			var meta := PI * 0.5
			vel = Vector2.from_angle(a + clampf(angle_difference(a, meta), -1.1 * dt, 1.1 * dt)) * v
		"cruza":
			vel = Vector2(-float(mov.get("lado", 1)) * v, 0.0)
		"persigue":
			var obj: Vector2 = juego.objetivo(pos)
			vel = Vector2(clampf((obj.x - pos.x) * 1.5, -v * 0.7, v * 0.7), v * 0.8)
	if _ancla > 0.0 and tipo != "fijo":
		vel = Vector2.ZERO
	# abajo está el jugador y el HUD: las naves que bajan se abren a los lados y salen por ahí
	if not jefe and tipo != "cruza" and pos.y > GR.ALTO * 0.62 and clase() != "roca":
		var lado3 := -1.0 if pos.x < GR.ANCHO * 0.5 else 1.0
		var k3 := clampf((pos.y - GR.ALTO * 0.62) / (GR.ALTO * 0.15), 0.0, 1.0)
		vel = Vector2(lerpf(vel.x, lado3 * maxf(v, 160.0) * 1.6, k3), vel.y * (1.0 - 0.85 * k3))
	pos += vel * dt
	var margen := 120.0
	if pos.y > GR.ALTO + 60.0 or (entro and (pos.x < -margen or pos.x > GR.ANCHO + margen)) or pos.y < -900.0 \
			or (tipo != "cruza" and (pos.x < -margen * 3.0 or pos.x > GR.ANCHO + margen * 3.0)):
		fuera = true
	if tipo == "cruza" and (pos.x < -margen * 2.5 or pos.x > GR.ANCHO + margen * 2.5):
		fuera = true


## Enemigo común: invocar/reanimar con su recarga; el ataque, con permiso del director, aviso de
## 0,5 s con la dirección fijada al empezarlo, y una sola forma recta.
func _armas_comun(dt: float, o: Vector2) -> void:
	for a in armas:
		var w0: Dictionary = a["w"]
		if String(w0["p"]) in ["invocar", "reanimar"]:
			a["cd"] = float(a["cd"]) - dt * float(juego.cad_k)
			if float(a["cd"]) <= 0.0:
				a["cd"] = float(w0["cd"])
				if String(w0["p"]) == "invocar":
					juego.invocar(String(w0["tipo"]), int(w0.get("n", 2)), o)
				else:
					juego.reanimar(o, int(w0.get("n", 2)))
	if _w_at.is_empty():
		return
	if _aviso >= 0.0:
		_aviso -= dt
		# el blanco queda fijo al empezar el aviso; si el tirador se mueve, la puntería lo sigue
		if forma != "muro":
			_dir = (_obj - o).normalized()
		if _aviso < 0.0:
			Patrones.disparar_forma(juego, fac, o, forma, _dir, _obj, _w_at)
		return
	_cd_at -= dt * float(juego.cad_k)
	if _cd_at > 0.0:
		return
	var obj: Vector2 = juego.objetivo(o)
	# nada dispara a menos de 25 % del alto del jugador
	if o.y > obj.y - GR.ALTO * 0.25:
		_cd_at = 0.3
		return
	var ok := false
	var dist := o.distance_to(obj)
	if puede_embestir() and randf() < float(juego.prob_embestida()):
		# embestida anunciada en vez del disparo: cuenta como un ataque apuntado más
		_emb_v = float(juego.vel_embestida())
		if juego.pedir_ataque(0, _emb_v, AVISO_EMB, 0.0, grupo, "embestida", dist):
			ataque = juego.ataques.back()
			_emb = "aviso"
			_emb_t = AVISO_EMB
			_emb_dir = (obj - o).normalized()
			_cd_at = 99.0
			return
	if forma == "rayo":
		var av := float(_w_at.get("aviso", 0.9))
		ok = juego.pedir_ataque(0, 0.0, av, float(_w_at.get("dur", 1.0)), grupo, "rayo", dist)
	else:
		ok = juego.pedir_ataque(Patrones.balas_de(forma, o, obj), Patrones.v_forma(_w_at), AVISO, 0.0, grupo,
			Juego.tipo_ataque(forma), absf(obj.y - o.y) if forma == "muro" else dist)
	if not ok:
		_cd_at = randf_range(0.15, 0.35)
		return
	ataque = juego.ataques.back()
	_cd_at = float(_w_at["cd"]) * 1.1
	_obj = obj
	_dir = Vector2.DOWN if forma == "muro" else (obj - o).normalized()
	if forma == "rayo":
		var est := {}
		Patrones.disparar(juego, fac, o, _w_at, est)
		if est.has("rayo"):
			var ry: Dictionary = est["rayo"]
			ry["sigue"] = self
			ry["off"] = Vector2.ZERO
			anclar_rayo(ry)
	else:
		_aviso = AVISO


## Se queda quieto mientras su rayo avisa y está encendido
func anclar_rayo(ry: Dictionary) -> void:
	var d := float(ry["dur"])
	_ancla = maxf(_ancla, float(ry["aviso"]) + (d if d > 0.0 else 1.0) - float(ry["t"]) + 0.05)


## Enemigos ligeros que se mueven (drones, constructoras, despojos, esquirlas, semillas) embisten
func puede_embestir() -> bool:
	return not jefe and clase() == "nave" and float(info.get("hp", 99)) <= 26.0 and String(mov.get("tipo", "")) != "cruza"


func embistiendo() -> bool:
	return _emb != ""


## Distancia de `p` a la línea por la que embiste (desde donde está ahora hacia adelante)
func distancia_embestida(p: Vector2) -> float:
	var t := maxf(0.0, (p - pos).dot(_emb_dir))
	return p.distance_to(pos + _emb_dir * t)


## Aviso: se frena, tiembla y marca su línea con gas; carga: cruza el campo en línea recta y sale
func _paso_embestida(dt: float) -> void:
	if _emb == "aviso":
		_emb_t -= dt
		vel *= maxf(0.0, 1.0 - 6.0 * dt)
		pos += vel * dt - _emb_dir * 14.0 * dt      # retrocede un poco: toma impulso
		if _emb_t <= 0.0:
			_emb = "carga"
			Sfx.play("tiro_enemigo")
		return
	vel = _emb_dir * _emb_v
	pos += vel * dt
	if juego.dibujar and juego.particulas != null and randf() < 0.6:
		var c: Color = GR.COLOR.get(fac, GR.COLOR["imperio"])[0]
		juego.particulas.gas(pos - _emb_dir * r, r * 1.1, c, 0.35, -_emb_dir * 40.0, 0.6, 0.8)
	if pos.y > GR.ALTO + 60.0 or pos.y < -120.0 or pos.x < -120.0 or pos.x > GR.ANCHO + 120.0:
		fuera = true


## Origen de la sesión de ataque de un jefe (la pieza puede moverse)
func _ses_origen() -> Vector2:
	var off: Vector2 = Vector2.ZERO
	if _ses.has("pieza"):
		off = (_ses["pieza"] as Dictionary)["off"]
	var w: Dictionary = (_ses["a"] as Dictionary)["w"]
	return pos + off + (w.get("off", Vector2.ZERO) as Vector2)


static func _n_estimado(juego, w: Dictionary) -> int:
	match String(w["p"]):
		"espiral", "espiral_doble":
			return int(w.get("brazos", 3)) * 2
		"flor":
			return int(w.get("petalos", 6)) * int(w.get("por", 5))
		"rafaga":
			return int(w.get("n", 6)) * int(w.get("lineas", 1))
		"racimo":
			return int(w.get("hijas", 12))
		"laser", "barrido", "amarre", "cortina":
			return int(w.get("n", 0))
	return maxi(1, int(round(float(w.get("n", 8)) * float(juego.dens) * 1.5)))


## Jefe: UN patrón a la vez. Aviso de 0,6 s con la dirección fijada, ~1,2 s de ataque de esa arma
## (cada descarga solo si cabe entera en el tope), y respiro antes de la siguiente.
func _armas_jefe(dt: float) -> void:
	var cand: Array = []
	for a in armas:
		cand.append([a, null])
	for p in piezas:
		if p["viva"]:
			for a in p["armas"]:
				cand.append([a, p])
	for c in cand:
		var a0: Dictionary = c[0]
		var w0: Dictionary = a0["w"]
		if String(w0["p"]) in ["invocar", "reanimar"]:
			a0["cd"] = float(a0["cd"]) - dt * float(juego.cad_k)
			if float(a0["cd"]) <= 0.0:
				a0["cd"] = float(w0["cd"])
				if String(w0["p"]) == "invocar":
					juego.invocar(String(w0["tipo"]), int(w0.get("n", 2)), pos)
				else:
					juego.reanimar(pos, int(w0.get("n", 2)))
	if _ses.is_empty():
		_ses_cd -= dt
		if _ses_cd > 0.0:
			return
		var lista: Array = []
		for c in cand:
			if String((c[0] as Dictionary)["w"]["p"]) not in ["invocar", "reanimar"]:
				lista.append(c)
		if lista.is_empty():
			return
		var c2: Array = lista[_ses_i % lista.size()]
		var a: Dictionary = c2[0]
		var w: Dictionary = a["w"]
		var es_rayo := String(w["p"]) in ["laser", "barrido", "amarre", "cortina", "relampago"]
		var sesion := sesion_jefe()
		var o0: Vector2 = pos + (Vector2.ZERO if c2[1] == null else ((c2[1] as Dictionary)["off"] as Vector2)) + (w.get("off", Vector2.ZERO) as Vector2)
		var obj0: Vector2 = juego.objetivo(o0)
		var ok := false
		if es_rayo:
			ok = juego.pedir_ataque(0, 0.0, AVISO_JEFE + float(w.get("aviso", 0.9)), float(w.get("dur", 1.0)), -1, "rayo")
		else:
			ok = juego.pedir_ataque(_n_estimado(juego, w), float(w.get("v", 150.0)) * Patrones.V_JEFE, AVISO_JEFE, sesion, -1,
				Juego.tipo_ataque(String(w["p"])), o0.distance_to(obj0))
		if not ok:
			_ses_cd = 0.15
			return
		_ses_i += 1
		_ses = {"a": a, "aviso": AVISO_JEFE, "t": sesion, "rayo": es_rayo, "hecho": false}
		if c2[1] != null:
			_ses["pieza"] = c2[1]
		var o: Vector2 = _ses_origen()
		_ses["obj"] = juego.objetivo(o)
		(a["est"] as Dictionary)["obj_fijo"] = _ses["obj"]
		a["cd"] = 0.0
		return
	if _ses.has("pieza") and not bool((_ses["pieza"] as Dictionary)["viva"]):
		_terminar_sesion()
		return
	if float(_ses["aviso"]) > 0.0:
		_ses["aviso"] = float(_ses["aviso"]) - dt
		return
	_ses["t"] = float(_ses["t"]) - dt
	var a3: Dictionary = _ses["a"]
	var w3: Dictionary = a3["w"]
	a3["cd"] = float(a3["cd"]) - dt * float(juego.cad_k) * (1.3 + 0.2 * fase)
	if float(a3["cd"]) <= 0.0 and not (bool(_ses["rayo"]) and bool(_ses["hecho"])):
		a3["cd"] = maxf(float(w3["cd"]), 0.12)
		if juego.balas.ene.n + _n_estimado(juego, w3) <= juego.tope_balas():
			_fuego_jefe(a3, _ses_origen())
			_ses["hecho"] = true
	if float(_ses["t"]) <= 0.0:
		_terminar_sesion()


func _terminar_sesion() -> void:
	if not _ses.is_empty():
		((_ses["a"] as Dictionary)["est"] as Dictionary).erase("obj_fijo")
	_ses = {}
	_ses_cd = maxf(0.25, Juego.RESPIRO - 0.15 * fase)


## Segundos de ataque de una sesión del jefe: 1,2 en la primera fase, más en las siguientes
func sesion_jefe() -> float:
	return ATAQUE_JEFE + 0.35 * fase


func _fuego_jefe(a: Dictionary, desde: Vector2) -> void:
	var w: Dictionary = a["w"]
	juego.dens_extra = 1.0
	Patrones.disparar(juego, fac, desde, w, a["est"])
	if juego.dibujar and juego.particulas != null:
		var cc: Color = GR.COLOR.get(fac, GR.COLOR["imperio"])[0]
		var fuerte := titan() and float(w.get("cd", 1.0)) >= 0.5
		if fuerte:
			_retro = 12.0
			juego.sacudir(3.0)
		if fuerte or randf() < 0.3:
			juego.particulas.gas(desde, 60.0 if fuerte else 30.0, cc, 0.4, Vector2(0, 60), 1.2, 1.6)
	if a["est"].has("rayo"):
		var ry: Dictionary = a["est"]["rayo"]
		ry["sigue"] = self
		ry["off"] = desde - pos
		anclar_rayo(ry)
		a["est"].erase("rayo")


func _armas(dt: float, lista: Array, o: Vector2) -> void:
	if not jefe:
		_armas_comun(dt, o)
		return
	for a in lista:
		a["cd"] = float(a["cd"]) - dt * float(juego.cad_k) * (1.3 if jefe else 1.0)
		if float(a["cd"]) > 0.0:
			continue
		var w: Dictionary = a["w"]
		if not jefe and String(w["p"]) not in ["invocar", "reanimar"]:
			var desde0: Vector2 = o + (w.get("off", Vector2.ZERO) as Vector2)
			# nada dispara a menos de 25 % del alto del jugador; turnos: no disparan todos a la vez
			if desde0.y > (juego.objetivo(desde0) as Vector2).y - GR.ALTO * 0.25 or not juego.pedir_turno():
				a["cd"] = randf_range(0.08, 0.25)
				continue
		a["cd"] = float(w["cd"])
		var desde: Vector2 = o + (w.get("off", Vector2.ZERO) as Vector2)
		match String(w["p"]):
			"invocar":
				juego.invocar(String(w["tipo"]), int(w.get("n", 2)), desde)
			"reanimar":
				juego.reanimar(desde, int(w.get("n", 2)))
			_:
				juego.dens_extra = 1.5 if jefe and not inter else (1.25 if jefe else 1.0)
				Patrones.disparar(juego, fac, desde, w, a["est"])
				juego.dens_extra = 1.0
				if jefe and juego.dibujar and juego.particulas != null:
					# disparo con peso: retroceso, sacudida y gas en la boca
					var cc: Color = GR.COLOR.get(fac, GR.COLOR["imperio"])[0]
					var fuerte := titan() and float(w.get("cd", 1.0)) >= 0.5
					if fuerte:
						_retro = 12.0
						juego.sacudir(3.0)
					if fuerte or randf() < 0.3:
						juego.particulas.gas(desde, 60.0 if fuerte else 30.0, cc, 0.4, Vector2(0, 60), 1.2, 1.6)
				# el rayo sigue a quien lo disparó
				if a["est"].has("rayo"):
					var ry: Dictionary = a["est"]["rayo"]
					ry["sigue"] = self
					ry["off"] = desde - pos
					a["est"].erase("rayo")


func _paso_corrosion(dt: float) -> void:
	if corr.is_empty():
		return
	var i := 0
	var dano := 0.0
	var dueno := -1
	while i < corr.size():
		var c: Dictionary = corr[i]
		c["t"] = float(c["t"]) - dt
		if float(c["t"]) <= 0.0:
			corr.remove_at(i)
			continue
		dano += float(c["dps"]) * dt
		dueno = int(c["dueno"])
		i += 1
	if dano > 0.0:
		recibir(dano, pos, dueno, 0.0, false)
		if randf() < 0.08 and juego.efectos != null:
			juego.efectos.corrosion(pos + Vector2(randf_range(-r, r), randf_range(-r, r) * 0.5), r * 1.2)


func corroer(cargas: int, dps: float, dueno: int) -> void:
	for k in cargas:
		if corr.size() >= 5:
			corr[0]["t"] = 3.0
			corr.push_back(corr.pop_front())
		else:
			corr.append({"t": 3.0, "dps": dps, "dueno": dueno})


# ================================================================ jefe

func _paso_jefe(dt: float) -> void:
	if muriendo >= 0.0:
		var antes := muriendo
		muriendo += dt
		# muerte en etapas: cadena de explosiones · colapso del núcleo · disolución
		if antes < 1.2 and muriendo >= 1.2 and juego.particulas != null:
			var cs0: Array = GR.COLOR.get(fac, GR.COLOR["imperio"])
			for k in 10:
				juego.particulas.gas(pos + Vector2.from_angle(TAU * k / 10.0) * r * 0.4, r * 1.2, cs0[0], 0.9, Vector2.from_angle(TAU * k / 10.0) * 160.0, 2.0, 2.2)
			for k in 24:
				juego.particulas.chispa(pos, Vector2.from_angle(randf() * TAU) * randf_range(300, 700), 40.0, cs0[0].lerp(Color.WHITE, 0.4), 0.5)
			juego.sacudir(16.0)
			juego.efectos.luz(pos, r * 3.0, cs0[0], 0.6, 1.2)
		vel = Vector2(0, 14)
		pos += vel * dt
		if randf() < 0.35:
			var off := Vector2(randf_range(-r * 1.3, r * 1.3), randf_range(-r, r))
			juego.efectos.explosion(pos + off, randf_range(40, 90), fac, randf() < 0.3)
			Sfx.play("boom")
		var k := clampf(muriendo / 2.4, 0.0, 1.0)
		for m in _mats_disolver:
			(m as ShaderMaterial).set_shader_parameter("corte", k)
		if muriendo > 2.6:
			muerto = true
		return
	# entrada
	if invul > 50.0:
		pos.y = lerpf(pos.y, _y_meta, clampf(dt * 1.4, 0.0, 1.0))
		if absf(pos.y - _y_meta) < 6.0:
			invul = 0.6
		_mover_piezas(dt)
		return
	invul = maxf(0.0, invul - dt)
	fase_t += dt
	_ancla = maxf(0.0, _ancla - dt)
	if titan():
		_danio_titan(dt)
	match String(fases[fase].get("mov", "quieto")):
		"vaiven":
			var objx := GR.ANCHO * 0.5 + sin(t * 0.35) * (GR.ANCHO * 0.22)
			vel = Vector2((objx - pos.x) * 1.5, (_y_meta + sin(t * 0.6) * 18.0 - pos.y) * 1.5)
		_:
			vel = Vector2((GR.ANCHO * 0.5 + sin(t * 0.2) * 20.0 - pos.x), (_y_meta - pos.y)) * 1.2
	vel.x = clampf(vel.x, -170.0, 170.0)
	if _ancla > 0.0 or (not _ses.is_empty() and bool(_ses["rayo"])):
		vel = Vector2.ZERO               # quieto mientras avisa o dispara un rayo
	pos += vel * dt
	_mover_piezas(dt)
	if invul <= 0.0:
		_armas_jefe(dt)
	if fase_t >= tiempo_fase() or fase_hp <= 0.0:
		_siguiente_fase()


## El Titán se va rompiendo: grietas con energía que se abren, humo, fuego de su color y trozos
func _danio_titan(dt: float) -> void:
	var perdido := 1.0 - clampf(fase_hp / maxf(fase_hpmax, 1.0), 0.0, 1.0)
	var g := clampf(fase * 0.34 + perdido * 0.3, 0.0, 1.0)
	if _overlay != null:
		_overlay.set_shader_parameter("grietas", g)
		_overlay.set_shader_parameter("energia", 0.35 + 0.3 * fase)
	if not juego.dibujar:
		return
	_humo_t -= dt
	if _humo_t <= 0.0 and g > 0.1:
		_humo_t = 0.35 / (0.5 + g * 2.0)
		var cs: Array = GR.COLOR.get(fac, GR.COLOR["imperio"])
		var p := pos + Vector2(randf_range(-r, r) * 0.9, randf_range(-r * 1.6, r * 1.2))
		juego.efectos.gas(p, randf_range(40, 70), Color(0.08, 0.07, 0.08), cs[1], 0.5, 1.8, Vector2(randf_range(-20, 20), -60), 1.5, 2.0, 0.55)
		juego.particulas.gas(p, randf_range(26, 44), cs[0], 0.45, Vector2(0, -40), 1.6, 1.3)
		if g > 0.6 and randf() < 0.3:
			var pal := Modelos.paleta(fac)
			juego.efectos.escombro(p, 14.0, pal["casco"], Vector2(randf_range(-80, 80), randf_range(40, 140)))


func _mover_piezas(dt: float) -> void:
	if _giro_piezas == 0.0:
		return
	for p in piezas:
		var o: Vector2 = p["off0"]
		var a := o.angle() + t * _giro_piezas
		var rr := Vector2(o.length(), o.length() * 0.72)
		p["off"] = Vector2(cos(a) * rr.x, sin(a) * rr.y)


func _siguiente_fase() -> void:
	_terminar_sesion()
	# quita lo que quedaba de la vida de la fase y cancela las balas
	hp = maxf(0.0, hp - maxf(fase_hp, 0.0))
	juego.cambio_de_fase(self)
	if fase + 1 >= fases.size():
		morir_jefe()
		return
	_empezar_fase(fase + 1)
	invul = 1.4
	Sfx.play("fase")
	if titan() and juego.dibujar:
		# cambio de fase: el casco revienta en varios puntos y suelta trozos
		var pal := Modelos.paleta(fac)
		for k in 6:
			var p := pos + Vector2(randf_range(-r, r), randf_range(-r * 1.5, r))
			juego.efectos.explosion(p, randf_range(50, 90), fac, true)
			juego.efectos.escombro(p, 22.0, pal["casco"], Vector2(randf_range(-120, 120), randf_range(60, 200)))


func morir_jefe() -> void:
	if muriendo >= 0.0:
		return
	muriendo = 0.0
	invul = 99.0
	if propulsor != null:
		propulsor.quitar()
		propulsor = null
	juego.pausa_impacto(0.18)
	juego.camara_lenta(1.2)
	juego.sacudir(14.0)
	Sfx.play("boom_grande")
	for p in piezas:
		if p["viva"]:
			p["viva"] = false
			juego.efectos.explosion(pos + (p["off"] as Vector2), 70.0, fac, true)
	# disolución con borde encendido del color de la facción
	var cs: Array = GR.COLOR.get(fac, GR.COLOR["imperio"])
	if modelo != null:
		for m in Modelos.mallas(modelo):
			var mi := m as MeshInstance3D
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/disolver.gdshader")
			var base := mi.get_active_material(0)
			if base is BaseMaterial3D:
				var bm := base as BaseMaterial3D
				sm.set_shader_parameter("albedo", bm.albedo_color)
				if bm.albedo_texture != null:
					sm.set_shader_parameter("albedo_tex", bm.albedo_texture)
					sm.set_shader_parameter("usa_tex", true)
			sm.set_shader_parameter("borde_color", cs[0])
			sm.set_shader_parameter("escala", 2.0)
			mi.material_override = sm
			mi.material_overlay = null
			_mats_disolver.append(sm)


# ================================================================ daño

## Daño en el punto p. Devuelve true si pegó (a la pieza o al cuerpo).
func recibir(dano: float, p: Vector2, dueno := -1, corrosion := 0.0, flash := true) -> bool:
	if muerto or muriendo >= 0.0:
		return false
	_ultimo_dano = t
	if jefe:
		for pz in piezas:
			if pz["viva"] and p.distance_squared_to(pos + (pz["off"] as Vector2)) < pow(float(pz["r"]) + 6.0, 2):
				if invul > 0.0:
					return true
				pz["hp"] = float(pz["hp"]) - dano
				if flash and float(pz["flash"]) <= 0.05:
					pz["flash"] = 1.0
				if float(pz["hp"]) <= 0.0:
					pz["viva"] = false
					juego.pieza_destruida(self, pz, dueno)
				return true
		if invul > 0.0:
			return p.distance_squared_to(pos) < r * r
		fase_hp -= dano
		hp -= dano
		if flash:
			_pulso_flash()
		if corrosion > 0.0:
			corroer(1, corrosion, dueno)
		return true
	hp -= dano
	if flash:
		_pulso_flash()
	if corrosion > 0.0:
		corroer(1, corrosion, dueno)
	if hp <= 0.0 and not muerto:
		muerto = true
		juego.enemigo_muerto(self, dueno)
	return true


## Golpe de bomba a un jefe: quita una fracción fija de la fase, sin que lo absorban las piezas.
func golpe_bomba(frac: float) -> void:
	if muerto or muriendo >= 0.0 or not jefe or invul > 50.0:
		return
	var d := fase_hpmax * frac
	fase_hp -= d
	hp -= d
	_pulso_flash()


## ¿Toca el círculo (p, radio) al cuerpo o a alguna pieza viva?
func toca(p: Vector2, radio: float) -> bool:
	if muerto or muriendo >= 0.0 or (jefe and invul > 50.0):
		return false
	var rr := r + radio
	if p.distance_squared_to(pos) < rr * rr:
		return true
	for pz in piezas:
		if pz["viva"]:
			var r2 := float(pz["r"]) + radio
			if p.distance_squared_to(pos + (pz["off"] as Vector2)) < r2 * r2:
				return true
	return false
