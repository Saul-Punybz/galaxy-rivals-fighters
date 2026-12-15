class_name Jugador
extends RefCounted
## Una nave jugable con sus armas, foco, 4 mejoras (ARMA, APOYO, ESCUDO, BOMBA; 0..4), bomba con
## recarga (la superarma de la raza), pasiva e injerto. `furia` es el medidor de la bomba (0..100).
## Seis naves, dos por raza (ligera y pesada):
##   Imperio:   Heraldo (cañones dorados · foco Lanza Solar · escudo de cristal)
##              Catedral (láser de carga al soltar + láseres finos · foco rayo ancho · 4 Chispas)
##   Marchitos: Carroñero (serpientes que buscan · foco rectas con corrosión · levanta Despojos)
##              Osario (chorros corrosivos en cono · foco rayo violeta · los corroídos estallan en serpientes)
##   Brotes:    Semilla (abanico de ráfagas · foco chorro + láser rojo · drones Polen · roce = savia)
##              Gran Tronco (triples ráfagas desde el casco · foco convergen · vainas que revientan · se cura)

const NAVES := {
	"heraldo": {"raza": "imperio", "vel": 255.0, "foco": 112.0, "hit": 2.6, "tam": 7.2, "escudo": 1, "recarga": 12.0, "k_jefe": 0.6, "cruce": 1.6},
	"catedral": {"raza": "imperio", "vel": 205.0, "foco": 96.0, "hit": 3.4, "tam": 9.4, "escudo": 2, "recarga": 10.0, "k_jefe": 0.75, "cruce": 2.1},
	"carronero": {"raza": "marchitos", "vel": 290.0, "foco": 128.0, "hit": 2.3, "tam": 7.2, "escudo": 0, "recarga": 14.0, "k_jefe": 1.1, "cruce": 1.55},
	"osario": {"raza": "marchitos", "vel": 220.0, "foco": 100.0, "hit": 3.1, "tam": 9.2, "escudo": 0, "recarga": 14.0, "k_jefe": 1.05, "cruce": 2.05},
	"semilla": {"raza": "brotes", "vel": 340.0, "foco": 150.0, "hit": 1.9, "tam": 6.9, "escudo": 0, "recarga": 14.0, "k_jefe": 0.8, "cruce": 1.5},
	"tronco": {"raza": "brotes", "vel": 225.0, "foco": 102.0, "hit": 3.1, "tam": 9.2, "escudo": 0, "recarga": 15.0, "k_jefe": 1.05, "cruce": 2.05},
}
const NOMBRES := {"heraldo": "HERALDO", "catedral": "CATEDRAL", "carronero": "CARROÑERO", "osario": "OSARIO", "semilla": "SEMILLA", "tronco": "GRAN TRONCO"}
const POR_RAZA := {"imperio": ["heraldo", "catedral"], "marchitos": ["carronero", "osario"], "brotes": ["semilla", "tronco"]}
const FURIA := {"imperio": "JUICIO SOLAR", "marchitos": "MAREA DE LA CRIPTA", "brotes": "TORMENTA DE ESPINAS"}
const INJERTOS := ["solar", "marchito", "brote", "jade", "cristal"]
const INJERTO_NOMBRE := {"solar": "INJERTO SOLAR", "marchito": "INJERTO MARCHITO", "brote": "INJERTO BROTE", "jade": "INJERTO DE JADE", "cristal": "INJERTO DE CRISTAL"}
const INJERTO_COLOR := {"solar": Color(1.0, 0.72, 0.25), "marchito": Color(0.68, 0.3, 1.0), "brote": Color(1.0, 0.3, 0.45),
	"jade": Color(0.15, 1.0, 0.55), "cristal": Color(0.4, 0.75, 1.0)}
const MEJORAS := ["arma", "apoyo", "escudo", "bomba"]
const MEJORA_MAX := 4
const MEJORA_COLOR := {"arma": Color(1.0, 0.42, 0.12), "apoyo": Color(0.35, 1.0, 0.55), "escudo": Color(0.45, 0.8, 1.0), "bomba": Color(1.0, 0.92, 0.3)}
const ESCUDO_COLOR := {"imperio": Color(0.5, 0.85, 1.0), "marchitos": Color(0.92, 0.86, 0.72), "brotes": Color(1.0, 0.55, 0.7)}
const BOMBA_BASE := 28.0          # segundos de recarga de la bomba sin mejora
const ESC := 2.8                  # escala de las bocas (naves grandes: ~10 % del ancho las ligeras, ~13 % las pesadas)
const ESC_BALA := 2.0             # escala del radio de los disparos
const ROCE_R := 22.0
const VIDAS := 3
## CASCO: puntos de vida de la nave (ligera 100, pesada 150). Una vida se pierde al vaciarlo.
const CASCO := {"heraldo": 100.0, "catedral": 150.0, "carronero": 100.0, "osario": 150.0, "semilla": 100.0, "tronco": 150.0}
const PELIGRO := 0.3
## ESQUIVA: impulso rápido en la dirección que llevas, girando sobre el eje, invulnerable mientras
## dura. Atravesar balas así cuenta como roce. 2 cargas que se recargan solas.
const ESQUIVA_CARGAS := 2
const ESQUIVA_RECARGA := 1.8
const ESQUIVA_T := 0.22
const ESQUIVA_LARGO := 0.18       # fracción del ancho del campo              # por debajo: barra roja que late, borde rojo, humo y chispas
## DEFENSA (que los errores cuesten): todas las naves empiezan con 1 carga de escudo que NO se
## recarga sola. La mejora ESCUDO da una carga más (tope 3 entre escudo y savia) y la recarga lenta,
## que se reinicia con cada golpe. APOYO absorbe como mucho un golpe cada 12 s. Tras un golpe,
## 0.5 s de invulnerabilidad. ASISTIDO: recarga aun sin mejora, más rápida, 0.8 s y APOYO cada 6 s.
const ESCUDO_TOPE := 3
const ESCUDO_RECARGA := [0.0, 24.0, 22.0, 20.0, 18.0]   # s por carga según la mejora ESCUDO
const INVUL_GOLPE := 0.5
const APOYO_CD := 12.0
const SAVIA_T := 30.0             # Gran Tronco: segundos para llenar la savia sin rozar
const FUSION_T := 0.6             # las 4 figuras giran hacia la nave y se funden con ella
const FUSION_ONDA := 170.0        # radio de la onda de gas que borra balas al fundirse
## Color de la cáscara del escudo en la nave (el HUD usa ESCUDO_COLOR): cristal imperial dorado,
## hueso marchito, savia de los brotes
const CASCARA := {"imperio": [Color(1.0, 0.78, 0.42), Color(1.0, 0.95, 0.8)],
	"marchitos": [Color(0.86, 0.8, 0.66), Color(0.62, 0.3, 1.0)],
	"brotes": [Color(1.0, 0.3, 0.4), Color(1.0, 0.62, 0.78)]}

var juego
var idx := 0
var nave := "heraldo"
var raza := "imperio"
var cfg: Dictionary
var pos := Vector2(315, 760)
var vidas := VIDAS
var casco := 100.0
var casco_max := 100.0
var casco_vis := 100.0            # tramo que se vacía con retardo en la barra
var golpe_t := 99.0               # segundos desde el último golpe
var _alarma_t := 0.0
var _humo_t := 0.0
var _flash := 0.0
var esquiva_cargas := ESQUIVA_CARGAS
var esquiva_recarga := 0.0        # 0..1 de la próxima carga
var esquiva_t := 0.0              # > 0 mientras dura la maniobra
var esquivas := 0
var _esq_dir := Vector2.RIGHT
var _esq_antes := false
var _ultima_dir := Vector2.RIGHT
var vidas_max := VIDAS
var _extra_sig := 250000          # puntos para la próxima vida extra
var _mv := Vector2.ZERO
var _alabeo := 0.0
var vivo := true                  # false = sin vidas (fuera de la partida)
var mejoras := {"arma": 0, "apoyo": 0, "escudo": 0, "bomba": 0}
## Las 4 figuras de colores: al juntar una de cada una sube el RANGO del arma (0..RANGO_MAX) y se
## empieza otra vuelta. Cada rango cambia cómo se ve y pega el arma de la nave.
const RANGO_MAX := 4
var rango := 0
var colores := {}                 # figuras de esta vuelta {tipo: true}
## nivel del arma principal 1..5 (= 1 + mejora ARMA)
var potencia: int:
	get:
		return 1 + int(mejoras["arma"])
	set(v):
		mejoras["arma"] = clampi(v - 1, 0, MEJORA_MAX)
var furia := 100.0                # medidor de la bomba: empieza cargada
var golpes_nivel := 0             # medallas: sin golpe / sin bomba
var bombas_nivel := 0
var cadena := 0                   # destrucciones encadenadas
var cadena_t := 0.0
var cadena_max := 0
var puntos := 0
var mult := 1.0
var roces := 0
var injertos_tomados := 0
var muertes := 0
var injerto := ""
var injerto_nivel := 0
var invul := 2.0
var escudo := 0                   # golpes que absorbe (Imperio)
var escudo_t := 0.0
var savia := 0.0                  # Brotes: 0..1; al llenarse da un escudo-savia
var savia_escudo := 0
var foco := false
var disparando := false
var amarre := 0.0                 # frenado por rayo de amarre
var furia_t := 0.0                # tiempo que le queda a la furia en curso
var asistido := false
var nodo: Node3D
var modelo: Node3D
var _pieza_injerto: Node3D
var _hitbox: MeshInstance3D
var _cascara: Node3D               # copia de la nave con la cáscara del escudo (siempre que haya)
var _cmat: ShaderMaterial
var _cargas_antes := 0
var _grieta := 0.0                # 1 al perder una carga (se resquebraja) y se apaga
var _forma := 1.0                 # 0..1 la cáscara se rehace al volver la primera carga
var _brillo := 0.0                # al ganar una carga
var _apoyo_cd := 0.0
var _fusion := -1.0               # segundos desde que se juntaron las 4 figuras (-1 = nada)
var _fusion_onda := false
var _fig_nodos: Array = []        # las 4 figuras que giran hacia la nave
var _fig_tipos: Array = []
var _fig_ant: Array = []           # dónde estaba cada figura el cuadro anterior (rastro)
var _haces_r: Array = []          # Catedral rango 1+: dos haces finos laterales
var _haz_heraldo: Dictionary = {} # Heraldo rango 4: haz solar continuo
var _trenza: Array = []           # Catedral rango 3+: el rayo cargado en dos haces que se cruzan
var propulsor: Propulsor
var _capa: ShaderMaterial          # energía en el casco (barrido al subir de nivel)
var _barrido := -1.0
var _bocas: Array = []            # bocas encendidas este instante {p (offset), t, c, tam}

# temporizadores de armas
var _cd := 0.0
var _cd2 := 0.0
var _cd3 := 0.0
var _cd_inj := 0.0
var _volea := 0
var _carga := 0.0
var _rayo_foco: Dictionary = {}
var _rayo_furia: Dictionary = {}
var _rayos_inj: Array = []
var _sin_roce := 0.0
var _furia_tick := 0.0
var _vainas: Array = []
var aliados: Array = []           # Despojos levantados {pos, t, cd, nodo}
var drones: Array = []            # Polen / Chispas {ang, cd, nodo}
var bajas := 0                    # para levantar Despojos


func _init(j, i: int, nave_: String) -> void:
	juego = j
	idx = i
	nave = nave_
	cfg = NAVES[nave].duplicate()
	# velocidad por tiempo de cruce del campo (respuesta inmediata, sin inercia); foco ~40 %
	cfg["vel"] = GR.ANCHO / float(cfg.get("cruce", 1.8))
	cfg["foco"] = float(cfg["vel"]) * 0.42
	raza = cfg["raza"]
	escudo = escudo_max()
	casco_max = float(CASCO.get(nave, 100.0))
	casco = casco_max
	casco_vis = casco_max


func hitbox() -> float:
	return float(cfg["hit"])


## Cargas de escudo posibles: 1 de serie + la mejora ESCUDO, tope 3
func escudo_max() -> int:
	return mini(ESCUDO_TOPE, 1 + int(mejoras["escudo"]))


## Segundos por carga que vuelve (0 = no se recarga): solo con la mejora ESCUDO, salvo en ASISTIDO
func recarga_escudo() -> float:
	var nv := int(mejoras["escudo"])
	if nv <= 0:
		return 20.0 if asistido else 0.0
	return float(ESCUDO_RECARGA[mini(nv, 4)]) * (0.7 if asistido else 1.0)


func cargas() -> int:
	return escudo + savia_escudo


func _invul_golpe() -> float:
	return 0.8 if asistido else INVUL_GOLPE


func recarga_bomba() -> float:
	return BOMBA_BASE - 3.0 * float(mejoras["bomba"])


func color() -> Color:
	return GR.UI_COLOR[raza]


# ================================================================ visual

func crear_nodo(padre: Node3D) -> void:
	nodo = Node3D.new()
	padre.add_child(nodo)
	modelo = Modelos.instancia(nave, float(cfg["tam"]))
	nodo.add_child(modelo)
	# motores: una llama por tobera real del modelo
	propulsor = Propulsor.crear(modelo, nave, float(cfg["tam"]), raza, 0.36, 0.055, 4)
	# capa de energía encima del casco (contraluz suave, barrido al subir de nivel)
	_capa = Enemigo._capa_casco(GR.COLOR[raza][0], float(cfg["tam"]), 0.35)
	for m in Modelos.mallas(modelo):
		if m != null and not (m in propulsor.llamas):
			(m as MeshInstance3D).material_overlay = _capa
	# hitbox visible en foco: punto blanco con borde de color
	_hitbox = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(1, 1)
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/bala_enemiga.gdshader")
	hm.render_priority = 4
	q.material = hm
	_hitbox.mesh = q
	var hr := hitbox() * 2.0 * 1.6
	_hitbox.scale = Vector3(hr * GR.K, 1, hr * GR.zs())
	_hitbox.position = Vector3(0, 3.0, 3.0 / tan(deg_to_rad(GR.PITCH)))
	_hitbox.set_instance_shader_parameter("color", Color.WHITE)
	nodo.add_child(_hitbox)
	# escudo: cáscara tenue ceñida a la silueta (la misma nave, inflada un poco a lo largo de sus
	# normales), de cristal, hueso o savia según la raza. Se ve siempre que haya cargas.
	_cmat = ShaderMaterial.new()
	_cmat.shader = load("res://shaders/cascara.gdshader")
	_cmat.render_priority = 1
	var cc: Array = CASCARA[raza]
	_cmat.set_shader_parameter("color", cc[0])
	_cmat.set_shader_parameter("color2", cc[1])
	_cmat.set_shader_parameter("raza", ["imperio", "marchitos", "brotes"].find(raza))
	_cmat.set_shader_parameter("tam", float(cfg["tam"]))
	_cmat.set_shader_parameter("grosor", float(cfg["tam"]) * 0.05)
	_cascara = Modelos.instancia(nave, float(cfg["tam"]))
	for m in Modelos.mallas(_cascara):
		(m as MeshInstance3D).material_override = _cmat
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(_cascara)
	_cargas_antes = cargas()
	_crear_drones()


func _crear_drones() -> void:
	for d in drones:
		if is_instance_valid(d["nodo"]):
			d["nodo"].queue_free()
	drones.clear()
	# APOYO: módulos acompañantes con su propio disparo (Chispas, Despojos, Polen); la Semilla
	# trae además 2 Polen de serie (su pasiva)
	var n := int(mejoras["apoyo"]) + (2 if nave == "semilla" else 0)
	for i in n:
		var mi: Node3D
		# APOYO también evoluciona: cada nivel, módulos más grandes y más encendidos
		var nv := float(mejoras["apoyo"])
		if raza == "marchitos":
			mi = Modelos.instancia("despojo", 2.6 + 0.3 * nv)
		else:
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = (0.62 if raza == "imperio" else 0.52) * (1.0 + 0.12 * nv)
			s.height = s.radius * (2.6 if raza == "imperio" else 2.0)
			s.radial_segments = 4 if raza == "imperio" else 8
			s.rings = 2 if raza == "imperio" else 4
			m.mesh = s
			var c := Color(1.0, 0.8, 0.35) if raza == "imperio" else Color(1.0, 0.45, 0.65)
			m.material_override = Modelos._mat(c, 0.0, 1.0, 2.0 + 0.4 * nv)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi = m
		if nodo != null:
			nodo.get_parent().add_child(mi)
		drones.append({"ang": TAU * i / maxf(n, 1), "cd": randf() * 0.4, "nodo": mi})


func _montar_injerto() -> void:
	if _pieza_injerto != null and is_instance_valid(_pieza_injerto):
		_pieza_injerto.queue_free()
	_pieza_injerto = null
	if injerto == "" or nodo == null:
		return
	# pieza añadida al casco: un cristal-arma del color del injerto a cada lado (crece con el nivel)
	var raiz := Node3D.new()
	var c: Color = INJERTO_COLOR[injerto]
	for lado in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.0
		cy.bottom_radius = 0.16 + 0.04 * injerto_nivel
		cy.height = 0.9 + 0.25 * injerto_nivel
		cy.radial_segments = 4 if injerto != "marchito" else 6
		mi.mesh = cy
		mi.material_override = Modelos._mat(c, 0.2, 0.3, 1.8)
		mi.rotation_degrees = Vector3(-90, 0, 0)
		mi.position = Vector3(lado * float(cfg["tam"]) * 0.42, 0.15, 0.1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	nodo.add_child(raiz)
	_pieza_injerto = raiz


func actualizar_nodo(t: float) -> void:
	if nodo == null:
		return
	nodo.visible = vivo and (invul <= 0.0 or fmod(t, 0.12) < 0.08 or furia_t > 0.0)
	nodo.position = GR.a3d(pos, 0.0)
	_alabeo = lerpf(_alabeo, -_mv.x * 0.7, 0.22)        # alabeo claro al ir de lado, vuelta suave
	if modelo != null:
		modelo.rotation.z = _alabeo
		if esquiva_t > 0.0:
			# gira sobre su eje durante la maniobra
			var kq := 1.0 - esquiva_t / ESQUIVA_T
			modelo.rotation.z = _alabeo - signf(_esq_dir.x if absf(_esq_dir.x) > 0.1 else 1.0) * TAU * kq
			if raza == "marchitos":
				# se deshace en sombra violeta y reaparece
				nodo.visible = vivo and (kq < 0.2 or kq > 0.8)
	_hitbox.visible = vivo and (foco or asistido)
	_dibujar_cascara()
	_dibujar_fusion()
	if propulsor != null:
		var emp := 1.0 - _mv.y * 0.9
		if foco:
			emp *= 0.6
		# el propulsor crece con el ARMA y con el RANGO
		propulsor.actualizar(emp * (1.0 + 0.07 * rango), _mv.x, 1.0 + 0.08 * int(mejoras["arma"]) + 0.07 * rango)
	if _capa != null:
		_capa.set_shader_parameter("barrido", _barrido)
		var e_carga := floorf(clampf(_carga / 1.4, 0.0, 1.0) * 3.0) / 3.0 * 0.5 if nave == "catedral" else 0.0
		# energía del casco por RANGO: vetas que laten, más vivas en cada rango
		var e_rango := 0.12 * rango + (0.1 if int(mejoras["arma"]) >= 4 else 0.0)
		_capa.set_shader_parameter("energia", maxf(e_carga, e_rango))
		_capa.set_shader_parameter("centro", nodo.global_position if nodo.is_inside_tree() else nodo.position)
		# daño por etapas en el casco: grietas con energía que se abren al bajar el casco
		_capa.set_shader_parameter("grietas", clampf((1.0 - casco / casco_max) * 1.3 - 0.15, 0.0, 1.0))
		_capa.set_shader_parameter("flash", _flash * 0.35)
	# bocas encendidas: se nota de qué cañón sale cada disparo (más grandes con el nivel de ARMA)
	var part: Particulas = juego.particulas if juego != null else null
	if part != null and vivo:
		if nave == "catedral" and _carga > 0.15:
			# carga del láser, sin tapar la nave: hilos dorados finos que corren por las láminas del
			# sol hacia el orbe y de ahí a la proa; al estar lista, un brillo firme y chico en la punta
			var kc := clampf(_carga / 1.4, 0.0, 1.0)
			var orbe := pos + Vector2(0, -6) * ESC
			var punta := pos + Vector2(0, -34) * ESC * 0.55
			for h in 1 + int(kc * 3.0):
				var a := randf() * TAU
				var desde := orbe + Vector2.from_angle(a) * randf_range(40.0, 70.0) * ESC * 0.4
				part.chispa(desde, (orbe - desde) * 5.0, 10.0, Color(1.0, 0.8, 0.35), 0.14)
			if kc > 0.5 and randf() < kc:
				part.chispa(orbe, (punta - orbe) * 6.0, 12.0, Color(1.0, 0.85, 0.45), 0.12)
			if kc >= 1.0:
				part.marca(punta, 16.0, Color(1.0, 0.8, 0.4), 0.9, Particulas.GAS)
		for b in _bocas:
			var kk: float = float(b["t"]) / 0.07
			part.marca(pos + (b["p"] as Vector2), float(b["tam"]) * (0.45 + 0.3 * kk) * (1.0 + 0.1 * rango), b["c"], 0.3 + 0.08 * int(mejoras["arma"]) + 0.05 * rango, Particulas.GAS)
	for d in drones:
		var mi: Node3D = d["nodo"]
		mi.visible = vivo
		mi.position = GR.a3d(_pos_dron(d), 0.4)
	for a in aliados:
		if is_instance_valid(a["nodo"]):
			(a["nodo"] as Node3D).position = GR.a3d(a["pos"], 0.0)


func _pos_dron(d: Dictionary) -> Vector2:
	var r := 105.0 if raza != "marchitos" else 120.0
	if foco:
		r *= 0.6
	return pos + Vector2(cos(d["ang"]), sin(d["ang"]) * 0.7) * r


func quitar_nodos() -> void:
	_cortar_fusion()
	for d in drones:
		if is_instance_valid(d["nodo"]):
			d["nodo"].queue_free()
	for a in aliados:
		if is_instance_valid(a["nodo"]):
			a["nodo"].queue_free()
	if nodo != null and is_instance_valid(nodo):
		nodo.queue_free()


# ================================================================ paso

## ent: {mover: Vector2, disparo: bool, foco: bool, furia: bool}
func paso(dt: float, ent: Dictionary) -> void:
	if not vivo:
		_apagar_rayos()
		return
	invul = maxf(0.0, invul - dt)
	amarre = maxf(0.0, amarre - dt)
	_paso_casco(dt)
	_apoyo_cd = maxf(0.0, _apoyo_cd - dt)
	_paso_fusion(dt)
	if _barrido >= 0.0:
		_barrido += dt * 1.6
		if _barrido > 1.0:
			_barrido = -1.0
	var bi := 0
	while bi < _bocas.size():
		_bocas[bi]["t"] = float(_bocas[bi]["t"]) - dt
		if float(_bocas[bi]["t"]) <= 0.0:
			_bocas.remove_at(bi)
		else:
			bi += 1
	if propulsor != null and juego.dibujar and juego.particulas != null:
		propulsor.estela(juego.particulas, dt, 22.0, 1.0)
	foco = bool(ent.get("foco", false))
	var antes_disp := disparando
	disparando = bool(ent.get("disparo", false))
	var mv: Vector2 = ent.get("mover", Vector2.ZERO)
	if mv.length() > 1.0:
		mv = mv.normalized()
	_mv = mv
	if mv.length() > 0.2:
		_ultima_dir = mv.normalized()
	var v := float(cfg["foco"] if foco else cfg["vel"])
	if amarre > 0.0:
		v *= 0.42
	_paso_esquiva(dt, bool(ent.get("esquiva", false)), mv)
	if esquiva_t > 0.0:
		pos += _esq_dir * (GR.ANCHO * ESQUIVA_LARGO / ESQUIVA_T) * dt
	else:
		pos += mv * v * dt
	if ent.has("delta"):
		pos += ent["delta"]
	pos.x = clampf(pos.x, 30.0, GR.ANCHO - 30.0)
	pos.y = clampf(pos.y, 60.0, GR.ALTO - 56.0)
	# roce: el multiplicador decae si no hay roce
	_sin_roce += dt
	if _sin_roce > 1.2:
		mult = maxf(1.0, mult - 0.6 * dt)
	# escudo: solo se recarga con la mejora ESCUDO (o en ASISTIDO), lento, y cada golpe reinicia
	cadena_t -= dt
	if cadena_t <= 0.0:
		cadena = 0
	if furia_t <= 0.0:
		furia = minf(100.0, furia + dt * 100.0 / recarga_bomba())
	var rec := recarga_escudo()
	if rec > 0.0 and escudo < escudo_max() and cargas() < ESCUDO_TOPE:
		escudo_t += dt
		if escudo_t >= rec:
			escudo += 1
			escudo_t = 0.0
			Sfx.play("escudo")
	else:
		escudo_t = 0.0
	if nave == "tronco" and savia_escudo < 1:
		savia += dt / SAVIA_T
	if savia >= 1.0 and savia_escudo < 1 and cargas() < ESCUDO_TOPE:
		savia = 0.0
		savia_escudo = 1
		Sfx.play("escudo")
	_mirar_cascara(dt)
	# furia
	if bool(ent.get("furia", false)) and furia >= 100.0 and furia_t <= 0.0:
		activar_furia()
	if furia_t > 0.0:
		_paso_furia(dt)
	# armas
	_cd -= dt
	_cd2 -= dt
	_cd3 -= dt
	_cd_inj -= dt
	if disparando:
		_disparar(dt)
	elif antes_disp and nave == "catedral":
		_soltar_carga()
	if not disparando:
		_carga = 0.0
	if not (disparando and foco):
		_quitar_rayo_foco()
	if not (disparando and nave == "catedral" and rango >= 1):
		_quitar_haces_rango()
	if not (disparando and not foco and nave == "heraldo" and rango >= 4) and not _haz_heraldo.is_empty():
		_haz_heraldo["vivo"] = false
		_haz_heraldo = {}
	_paso_trenza(dt)
	if disparando and injerto != "":
		_disparar_injerto(dt)
	else:
		_quitar_rayos_injerto()
	_paso_vainas(dt)
	_paso_drones(dt)
	_paso_aliados(dt)


func _apagar_rayos() -> void:
	_quitar_rayo_foco()
	_quitar_rayos_injerto()
	_quitar_haces_rango()
	if not _haz_heraldo.is_empty():
		_haz_heraldo["vivo"] = false
		_haz_heraldo = {}
	if not _rayo_furia.is_empty():
		_rayo_furia["vivo"] = false
		_rayo_furia = {}


func _quitar_rayo_foco() -> void:
	if not _rayo_foco.is_empty():
		_rayo_foco["vivo"] = false
		_rayo_foco = {}


func _quitar_haces_rango() -> void:
	for r in _haces_r:
		r["vivo"] = false
	_haces_r.clear()


func _quitar_rayos_injerto() -> void:
	for r in _rayos_inj:
		r["vivo"] = false
	_rayos_inj.clear()


func _rayo_propio(o: Vector2, ang: float, ancho: float, dps: float, c: Color) -> Dictionary:
	var r: Dictionary = juego.rayos.nuevo(o, ang, 1000.0, ancho * ESC_BALA * 1.1, c, 0.0, -1.0, false)
	r["dps"] = dps
	r["dueno"] = idx
	return r


func _bala(p: Vector2, ang: float, v: float, forma: int, c: Color, radio: float, dano: float, perfora := 1) -> int:
	# naves grandes: las bocas se separan y los disparos engordan, pero translúcidos
	var q := pos + (p - pos) * ESC
	juego.balas.nivel_actual = float(mejoras["arma"])
	# boca encendida un instante (una por boca)
	var off := q - pos
	var nueva := true
	for b in _bocas:
		if (b["p"] as Vector2).distance_squared_to(off) < 16.0:
			b["t"] = 0.07
			nueva = false
			break
	if nueva and _bocas.size() < 12 and absf(off.x) < 200.0 and absf(off.y) < 200.0:
		_bocas.append({"p": off, "t": 0.07, "c": Color(c, 1.0), "tam": radio * ESC_BALA * (2.0 + 0.35 * int(mejoras["arma"]))})
	return juego.balas.del_jugador(q, Vector2.from_angle(ang) * v, forma, Color(c, c.a * 0.85), radio * ESC_BALA, dano, idx, perfora)


const ARRIBA := -PI * 0.5


func _disparar(dt: float) -> void:
	var cs: Array = GR.COLOR[raza]
	var P := potencia
	match nave:
		"heraldo":
			# RANGO: 1 lanza más gruesa y que pega más · 2 se suman dos cañones
			# en las puntas de ala · 3 lanzas gemelas desde las alas · 4 haz solar continuo en la proa
			var R := rango
			if foco:
				var o := pos + Vector2(0, -20)
				if _rayo_foco.is_empty():
					_rayo_foco = _rayo_propio(o, ARRIBA, 6.0 + 1.0 * P + 1.5 * R, 70.0 + 22.0 * P + 22.0 * R, Color(1.0, 0.62, 0.18))
					_rayo_foco["estilo"] = "solar"
					Sfx.play("rayo")
				_rayo_foco["o"] = o
			if _cd <= 0.0:
				_cd = 0.065
				_volea += 1
				var c := Color(1.0, 0.8, 0.35, 0.85)
				for lado in [-1.0, 1.0]:
					_bala(pos + Vector2(lado * 4.5, -18), ARRIBA, 950.0, Balas.GRANO, c, 6.5, 2.5)
				if P >= 2:
					for lado in [-1.0, 1.0]:
						_bala(pos + Vector2(lado * 16.0, -10), ARRIBA + lado * 0.07 * (1 if not foco else 0), 880.0, Balas.GRANO, c, 4.5, 2.4)
				if P >= 4:
					for lado in [-1.0, 1.0]:
						_bala(pos + Vector2(lado * 22.0, -4), ARRIBA + lado * 0.18 * (1 if not foco else 0.2), 860.0, Balas.GRANO, c, 4.5, 2.2)
				if R >= 2 and _volea % 2 == 0:
					# cañones de las puntas de ala: granos naranja más largos
					for lado in [-1.0, 1.0]:
						_bala(pos + Vector2(lado * 27.0, -2), ARRIBA + lado * 0.05 * (1 if not foco else 0), 900.0, Balas.GRANO, Color(1.0, 0.62, 0.2, 0.85), 5.5, 1.4)
				if _volea % 3 == 0:
					var cl := Color(1.0, 0.55, 0.15, 0.9)
					var kl := 1.0 + 0.3 * mini(R, 1) + 0.07 * R
					_bala(pos + Vector2(0, -24), ARRIBA, 760.0, Balas.LANZA, cl, 5.0 + 0.5 * P + 0.9 * R, (8.0 + 2.0 * P) * kl, 3)
					if R >= 3:
						for lado in [-1.0, 1.0]:
							_bala(pos + Vector2(lado * 20.0, -10), ARRIBA, 760.0, Balas.LANZA, cl, 4.5 + 0.5 * P, (2.5 + 0.6 * P) * kl, 1)
				Sfx.play("tiro_imperio")
			if R >= 4 and not foco:
				var oh := pos + Vector2(0, -24) * ESC * 0.5
				if _haz_heraldo.is_empty():
					_haz_heraldo = _rayo_propio(oh, ARRIBA, 2.2, 55.0, Color(1.0, 0.66, 0.22))
					_haz_heraldo["estilo"] = "solar"
				_haz_heraldo["o"] = oh
		"catedral":
			# RANGO: 1 dos haces finos laterales · 2 el rayo cargado salta a otra unidad · 3 haz
			# trenzado doble · 4 la carga deja una llamarada solar que sigue quemando
			var R2 := rango
			if foco:
				var o2 := pos + Vector2(0, -28)
				if _rayo_foco.is_empty():
					_rayo_foco = _rayo_propio(o2, ARRIBA, 7.0 + 1.0 * P + 1.5 * R2, 95.0 + 26.0 * P + 26.0 * R2, Color(1.0, 0.7, 0.25))
					_rayo_foco["estilo"] = "solar"
					Sfx.play("rayo")
				_rayo_foco["o"] = pos + Vector2(0, -34) * ESC * 0.55
			else:
				_carga = minf(1.4, _carga + dt)
			if R2 >= 1:
				if _haces_r.is_empty():
					for lado in [-1.0, 1.0]:
						var hr := _rayo_propio(pos, ARRIBA, 1.2 + 0.2 * R2, 18.0 + 5.0 * R2, Color(1.0, 0.72, 0.3))
						hr["estilo"] = "solar"
						_haces_r.append(hr)
				for k in _haces_r.size():
					_haces_r[k]["o"] = pos + Vector2((-1.0 if k == 0 else 1.0) * 24.0 * ESC * 0.55, -4.0 * ESC)
			# láseres finos automáticos desde las cúpulas, al enemigo más cercano
			if _cd2 <= 0.0:
				_cd2 = maxf(0.16, 0.36 - 0.04 * P)
				var blanco: Vector2 = juego.enemigo_cercano(pos, 520.0)
				if blanco.x != INF:
					for lado in ([-1.0, 1.0] if P >= 3 else [1.0 if _volea % 2 == 0 else -1.0]):
						var o3 := pos + Vector2(lado * 18.0, -6)
						var r: Dictionary = juego.rayos.nuevo(o3, (blanco - o3).angle(), o3.distance_to(blanco), 2.6, Color(1.0, 0.8, 0.4), 0.0, 0.09, false)
						r["estilo"] = "solar"
						r["dps"] = (6.0 + 1.5 * P) / 0.09
						r["dueno"] = idx
				_volea += 1
			if _cd <= 0.0:
				_cd = 0.09
				var c2 := Color(1.0, 0.85, 0.45, 1.0)
				for lado in [-1.0, 1.0]:
					_bala(pos + Vector2(lado * 3.0, -24), ARRIBA, 900.0, Balas.GRANO, c2, 4.6, (2.6 + 0.3 * P) * 0.09 / 0.14)
				Sfx.play("tiro_imperio")
		"carronero":
			if _cd <= 0.0:
				_cd = 0.13
				var n := 2 + P
				for k in n:
					var desv := (k - (n - 1) * 0.5) * (0.22 if not foco else 0.035)
					var i := _bala(pos + Vector2((k - (n - 1) * 0.5) * (6.0 if foco else 4.0), -14), ARRIBA + desv, 560.0 if not foco else 700.0,
						Balas.GLOBO, Color(0.7, 0.32, 1.0, 0.8), 6.0, 2.4 if not foco else 2.0)
					if i >= 0:
						var p: Balas.Pool = juego.balas.jug
						if foco:
							p.comp[i] = Balas.SENO
							p.a2[i] = 3.0
							p.acc[i] = 3.0          # corrosión (dps por carga)
						else:
							p.comp[i] = Balas.BUSCA
							p.a1[i] = 5.0
							p.a2[i] = 9.0
						p.a3[i] = k * 1.7
				Sfx.play("tiro_marchitos")
		"osario":
			if foco:
				var o4 := pos + Vector2(0, -26)
				if _rayo_foco.is_empty():
					_rayo_foco = _rayo_propio(o4, ARRIBA, 12.0 + 2.0 * P, 80.0 + 20.0 * P, Color(0.62, 0.26, 1.0))
					_rayo_foco["corr"] = 4.0
					Sfx.play("rayo")
				_rayo_foco["o"] = o4
			if _cd <= 0.0:
				_cd = 0.05
				var cono := deg_to_rad(70.0 if not foco else 26.0)
				for k in 2 + int(P / 2):
					var a := ARRIBA + randf_range(-cono * 0.5, cono * 0.5)
					var i2 := _bala(pos + Vector2(0, -20), a, randf_range(330, 420), Balas.GLOBO, Color(0.55, 0.22, 0.95, 0.55), 10.0, 1.1 + 0.15 * P, 2)
					if i2 >= 0:
						juego.balas.jug.vida[i2] = 0.55 + 0.05 * P
						juego.balas.jug.acc[i2] = 2.5
				if randf() < 0.3:
					juego.efectos.corrosion(pos + Vector2(randf_range(-30, 30), -60 - randf() * 60), 30.0)
				Sfx.play("tiro_marchitos")
		"semilla":
			if foco:
				var o5 := pos + Vector2(0, -16)
				if _rayo_foco.is_empty():
					_rayo_foco = _rayo_propio(o5, ARRIBA, 3.0, 40.0 + 14.0 * P, Color(1.0, 0.18, 0.15))
				_rayo_foco["o"] = o5
			if _cd <= 0.0:
				_cd = 0.075
				_volea += 1
				var n2 := 3 + 2 * P
				var ab := deg_to_rad(64.0 if not foco else 7.0)
				for k in n2:
					var a2 := ARRIBA + (0.0 if n2 == 1 else lerpf(-ab * 0.5, ab * 0.5, float(k) / (n2 - 1)))
					var c3 := Color(1.0, 0.25, 0.2, 0.42) if (k + _volea) % 3 != 0 else Color(1.0, 0.42, 0.65, 0.42)
					_bala(pos + Vector2(0, -12), a2 + randf_range(-0.02, 0.02), 980.0, Balas.ESPINA, c3, 3.2, 1.25)
				Sfx.play("tiro_brotes")
		"tronco":
			if _cd <= 0.0:
				_cd = 0.16
				var puntos_casco := [Vector2(-22, -4), Vector2(0, -26), Vector2(22, -4)]
				var foco_p := pos + Vector2(0, -220)
				for pc in puntos_casco:
					var o6: Vector2 = pos + pc
					var a3: float = ARRIBA + (pc.x * 0.008) if not foco else (foco_p - o6).angle()
					for k in 3:
						_bala(o6 + Vector2.from_angle(a3) * k * 14.0, a3, 900.0, Balas.ESPINA, Color(1.0, 0.22, 0.18, 0.7), 3.4, 1.4 + 0.25 * P)
					if _volea % 2 == 0:
						var r2: Dictionary = juego.rayos.nuevo(o6, a3, 700.0 if not foco else o6.distance_to(foco_p) + 200.0, 3.0, Color(1.0, 0.2, 0.2), 0.0, 0.08, false)
						r2["dps"] = (2.0 + 0.6 * P) / 0.08
						r2["dueno"] = idx
				_volea += 1
				Sfx.play("tiro_brotes")
			if _cd3 <= 0.0:
				_cd3 = maxf(0.6, 1.3 - 0.12 * P)
				_vainas.append({"pos": pos + Vector2(0, -20), "vel": Vector2(randf_range(-40, 40), -380), "t": 0.0})


func _soltar_carga() -> void:
	if _carga < 0.3:
		return
	var k := _carga / 1.4
	var o := pos + Vector2(0, -34) * ESC * 0.55            # punta de la proa
	var R := rango
	var ancho := 8.0 + 9.0 * k
	var dps := (300.0 + 360.0 * k + 40.0 * potencia) * (1.0 + 0.05 * R)
	var cr := Color(1.0, 0.68, 0.2)
	if R >= 3:
		# haz trenzado doble: dos haces que se cruzan una y otra vez sobre la columna
		for s in [-1.0, 1.0]:
			var rt: Dictionary = juego.rayos.nuevo(o, ARRIBA, 1000.0, ancho * 0.72, cr, 0.0, 0.5, false)
			rt["estilo"] = "solar"
			rt["dps"] = dps * 0.55
			rt["dueno"] = idx
			_trenza.append({"r": rt, "x0": o.x, "s": s, "t": 0.0, "amp": 8.0 + 6.0 * k})
	else:
		# estrecho (máx. ~1/3 del ancho de la nave), se abre rápido, se sostiene y se adelgaza
		var r: Dictionary = juego.rayos.nuevo(o, ARRIBA, 1000.0, ancho, cr, 0.0, 0.45, false)
		r["estilo"] = "solar"
		r["dps"] = dps
		r["dueno"] = idx
	if R >= 2:
		# el rayo salta de la primera unidad que toca a la más cercana
		var t1 = _blanco_columna(o, ancho)
		if t1 != null:
			var desde: Vector2 = t1.pos
			var tocados: Array = [t1]
			for salto in 1:
				var b: Dictionary = juego.enemigo_cercano_excepto(desde, 380.0, tocados)
				if b.is_empty():
					break
				var p2: Vector2 = b["pos"]
				var rs: Dictionary = juego.rayos.nuevo(desde, (p2 - desde).angle(), desde.distance_to(p2), 4.0 + 4.0 * k, cr, 0.0, 0.4, false)
				rs["estilo"] = "solar"
				rs["dps"] = dps * 0.15
				rs["dueno"] = idx
				tocados.append(b["obj"])
				desde = p2
	if R >= 4 and k > 0.5:
		# llamarada solar: la columna sigue ardiendo donde se soltó y se va apagando
		var rl: Dictionary = juego.rayos.nuevo(o, ARRIBA, 1000.0, 5.0 + 4.0 * k, Color(1.0, 0.5, 0.12), 0.0, 2.2, false)
		rl["estilo"] = "solar"
		rl["dps"] = 25.0 + 25.0 * k
		rl["dueno"] = idx
		_trenza.append({"r": rl, "llama": true, "t": 0.0, "a0": float(rl["ancho"])})
	pos.y = minf(pos.y + 6.0 + 6.0 * k, GR.ALTO - 56.0)    # retroceso leve
	juego.sacudir(1.5 + 2.0 * k)
	Sfx.play("rayo")
	_carga = 0.0


## Primera unidad que toca una columna hacia arriba desde `o` (la más baja)
func _blanco_columna(o: Vector2, ancho: float):
	var mejor = null
	var my := -INF
	for e in juego.enemigos:
		if e.muerto or e.muriendo >= 0.0 or e.pos.y > o.y or e.pos.y < -20.0 or (e.jefe and e.invul > 50.0):
			continue
		if absf(e.pos.x - o.x) < e.r + ancho and e.pos.y > my:
			my = e.pos.y
			mejor = e
	return mejor


## Catedral rango 3+: los dos haces cargados se cruzan; rango 4: la llamarada se adelgaza y suelta brasas
func _paso_trenza(dt: float) -> void:
	var i := 0
	var part: Particulas = juego.particulas if juego != null and juego.dibujar else null
	while i < _trenza.size():
		var tz: Dictionary = _trenza[i]
		var r: Dictionary = tz["r"]
		if not r["vivo"]:
			_trenza.remove_at(i)
			continue
		tz["t"] = float(tz["t"]) + dt
		var t := float(tz["t"])
		if tz.get("llama", false):
			var kk := clampf(t / 2.2, 0.0, 1.0)
			r["ancho"] = float(tz["a0"]) * (1.0 - 0.75 * kk)
			r["dps"] = float(r["dps"]) * (1.0 - dt * 0.35)
			if part != null and randf() < 0.7:
				var o: Vector2 = r["o"]
				part.chispa(Vector2(o.x + randf_range(-6.0, 6.0), randf_range(40.0, o.y)), Vector2(randf_range(-50, 50), -randf_range(120, 260)),
					randf_range(5.0, 9.0), Color(1.0, 0.55, 0.15), randf_range(0.25, 0.45))
		else:
			var o2: Vector2 = r["o"]
			o2.x = float(tz["x0"]) + sin(t * 26.0) * float(tz["amp"]) * float(tz["s"])
			r["o"] = o2
		i += 1


# ================================================================ escudo visible

## Lee los cambios de cargas: se resquebraja al perder una, estalla al quedarse sin ninguna y se
## rehace (asoma mientras vuelve la primera carga)
func _mirar_cascara(dt: float) -> void:
	var c := cargas()
	if c < _cargas_antes:
		if c == 0:
			_forma = 0.0
			_astillas(true)
		else:
			_grieta = 1.0
			_astillas(false)
	elif c > _cargas_antes:
		_brillo = 1.0
		if _cargas_antes == 0:
			_forma = maxf(_forma, 0.25)
	_cargas_antes = c
	_grieta = maxf(0.0, _grieta - dt * 1.4)
	_brillo = maxf(0.0, _brillo - dt * 2.2)
	if c > 0:
		_forma = minf(1.0, _forma + dt / 0.45)
	else:
		var rec := recarga_escudo()
		var prog := escudo_t / rec if rec > 0.0 else 0.0
		if raza == "brotes":
			prog = maxf(prog, savia)
		_forma = clampf((prog - 0.5) / 0.5, 0.0, 1.0) * 0.7


func _astillas(estalla: bool) -> void:
	var part: Particulas = juego.particulas if juego != null and juego.dibujar else null
	if part == null:
		return
	var cc: Array = CASCARA[raza]
	var r := float(cfg["tam"]) * 3.2
	for k in (18 if estalla else 6):
		var a := randf() * TAU
		var o := pos + Vector2(cos(a), sin(a) * 0.8) * r
		part.chispa(o, Vector2.from_angle(a) * randf_range(160.0, 340.0 if estalla else 220.0), randf_range(6.0, 12.0), Color(cc[0], 0.9), randf_range(0.18, 0.32))
	if estalla:
		for k in 6:
			var a2 := TAU * k / 6.0 + randf() * 0.5
			part.gas(pos + Vector2.from_angle(a2) * r, randf_range(9.0, 14.0), Color((cc[0] as Color).darkened(0.35), 0.22), 0.3, Vector2.from_angle(a2) * 200.0, 0.7, 0.8)


func _dibujar_cascara() -> void:
	if _cascara == null:
		return
	var c := cargas()
	var vis := vivo and nodo.visible and (c > 0 or _forma > 0.02 or _grieta > 0.0)
	_cascara.visible = vis
	if not vis:
		return
	if modelo != null:
		_cascara.rotation = modelo.rotation
	var fuerza: float = [0.4, 0.38, 0.65, 0.95][mini(c, 3)]
	_cmat.set_shader_parameter("fuerza", fuerza)
	_cmat.set_shader_parameter("grieta", _grieta)
	_cmat.set_shader_parameter("forma", _forma)
	_cmat.set_shader_parameter("brillo", _brillo)
	_cmat.set_shader_parameter("centro", nodo.global_position if nodo.is_inside_tree() else nodo.position)


# ================================================================ las 4 figuras

## Se juntaron las 4: giran hacia la nave y se funden con ella; al fundirse, onda de gas de la raza
## que borra las balas cercanas. ~0.6 s, sin parar el juego.
func _empezar_fusion() -> void:
	_cortar_fusion()
	_fusion = 0.0
	_fusion_onda = false
	_fig_tipos = MEJORAS.duplicate()
	if juego != null and juego.dibujar and juego.raiz_ent != null:
		for t in _fig_tipos:
			var n: Node3D = juego._nodo_item("mejora", t)
			juego.raiz_ent.add_child(n)
			_fig_nodos.append(n)
	Sfx.play("injerto")


func _cortar_fusion() -> void:
	for n in _fig_nodos:
		if is_instance_valid(n):
			n.queue_free()
	_fig_nodos.clear()
	_fig_ant.clear()
	_fusion = -1.0


func _paso_fusion(dt: float) -> void:
	if _fusion < 0.0:
		return
	_fusion += dt
	if not _fusion_onda and _fusion >= FUSION_T * 0.7:
		_fusion_onda = true
		juego.balas.cancelar(pos, FUSION_ONDA)
		_barrido = 0.0
		juego.sacudir(2.0)
		var part: Particulas = juego.particulas if juego.dibujar else null
		if part != null:
			# onda de gas del color de la raza: sale de la nave y se deshace
			# (nube que se abre en remolino, con velocidades y tamaños distintos: no un anillo)
			var cg: Color = GR.COLOR[raza][0]
			var cg2: Color = GR.COLOR[raza][1]
			for k in 40:
				var a := randf() * TAU
				var rapidez := randf_range(0.35, 1.0)
				var dir := Vector2.from_angle(a) * rapidez + Vector2.from_angle(a + PI * 0.5) * 0.35
				part.gas(pos + Vector2.from_angle(a) * randf_range(10.0, 40.0), randf_range(18.0, 34.0), Color(cg.lerp(cg2, randf() * 0.5), randf_range(0.16, 0.3)),
					randf_range(0.24, 0.38), dir * FUSION_ONDA * 3.6, 0.6, 1.4)
	if _fusion >= FUSION_T:
		_cortar_fusion()


func _dibujar_fusion() -> void:
	if _fusion < 0.0 or _fig_nodos.is_empty():
		return
	var k := clampf(_fusion / (FUSION_T * 0.7), 0.0, 1.0)
	var e := k * k
	var part: Particulas = juego.particulas
	for i in _fig_nodos.size():
		var n: Node3D = _fig_nodos[i]
		if not is_instance_valid(n):
			continue
		n.visible = k < 1.0
		var ang := TAU * i / 4.0 + PI * 0.25 + e * PI * 1.6
		var p := pos + Vector2(cos(ang), sin(ang) * 0.8) * lerpf(150.0, 0.0, e)
		n.position = GR.a3d(p, 0.8)
		(n.get_child(0) as Node3D).rotation = Vector3(0.6, _fusion * 9.0, 0.0)
		n.scale = Vector3.ONE * (1.15 - 0.75 * e)
		if part != null and k < 1.0:
			# deja un rastro continuo de gas de su color al girar
			var ant: Vector2 = _fig_ant[i] if i < _fig_ant.size() else p
			for q in 3:
				part.gas(ant.lerp(p, (q + 1) / 3.0), 13.0, Color(MEJORA_COLOR[_fig_tipos[i]], 0.3), 0.22, Vector2.ZERO, 0.7, 0.4)
		if i < _fig_ant.size():
			_fig_ant[i] = p
		else:
			_fig_ant.append(p)


func _paso_vainas(dt: float) -> void:
	var i := 0
	while i < _vainas.size():
		var v: Dictionary = _vainas[i]
		v["t"] = float(v["t"]) + dt
		v["pos"] = (v["pos"] as Vector2) + (v["vel"] as Vector2) * dt
		if float(v["t"]) > 0.42:
			for k in 10:
				_bala(v["pos"], TAU * k / 10.0 + randf() * 0.2, 520.0, Balas.ESPINA, Color(1.0, 0.4, 0.6, 0.7), 3.4, 2.2)
			juego.efectos.luz(v["pos"], 26.0, Color(1.0, 0.4, 0.55), 0.18, 0.8)
			_vainas.remove_at(i)
			continue
		if randf() < 0.5:
			juego.efectos.luz(v["pos"], 10.0, Color(1.0, 0.35, 0.5), 0.12, 0.7)
		i += 1


func _paso_drones(dt: float) -> void:
	for d in drones:
		d["ang"] = float(d["ang"]) + dt * (2.4 if raza == "brotes" else (0.8 if raza == "marchitos" else 1.4))
		if not disparando:
			continue
		d["cd"] = float(d["cd"]) - dt
		if float(d["cd"]) <= 0.0:
			var p := _pos_dron(d)
			var o := pos + (p - pos) / ESC          # _bala vuelve a escalar desde pos
			match raza:
				"imperio":
					d["cd"] = 0.16
					_bala(o, ARRIBA, 860.0, Balas.GRANO, Color(1.0, 0.82, 0.4, 0.6), 3.6, 1.8)
				"marchitos":
					d["cd"] = 0.3
					var j := _bala(o, ARRIBA, 520.0, Balas.GLOBO, Color(0.6, 0.3, 1.0, 0.6), 4.0, 2.0)
					if j >= 0:
						juego.balas.jug.comp[j] = Balas.BUSCA
						juego.balas.jug.a1[j] = 4.0
						juego.balas.jug.a2[j] = 6.0
				_:
					d["cd"] = 0.2
					_bala(o, ARRIBA + randf_range(-0.05, 0.05), 760.0, Balas.ESPINA, Color(1.0, 0.5, 0.7, 0.6), 2.4, 1.1)


func _paso_aliados(dt: float) -> void:
	var i := 0
	while i < aliados.size():
		var a: Dictionary = aliados[i]
		a["t"] = float(a["t"]) - dt
		var lado := -1.0 if i % 2 == 0 else 1.0
		var meta := pos + Vector2(lado * (44.0 + 24.0 * int(i / 2)), 18.0)
		a["pos"] = (a["pos"] as Vector2).lerp(meta, clampf(dt * 5.0, 0.0, 1.0))
		a["cd"] = float(a["cd"]) - dt
		if float(a["cd"]) <= 0.0 and disparando:
			a["cd"] = 0.3
			var j := _bala(a["pos"], ARRIBA, 520.0, Balas.GLOBO, Color(0.6, 0.3, 1.0, 0.6), 5.0, 2.0)
			if j >= 0:
				juego.balas.jug.comp[j] = Balas.BUSCA
				juego.balas.jug.a1[j] = 4.0
				juego.balas.jug.a2[j] = 6.0
		if float(a["t"]) <= 0.0:
			juego.efectos.explosion(a["pos"], 30.0, "marchitos")
			if is_instance_valid(a["nodo"]):
				a["nodo"].queue_free()
			aliados.remove_at(i)
			continue
		i += 1


## Pasiva del Carroñero: cada 10 bajas se levanta un Despojo aliado (máx. 3) que dura 10 s
func contar_baja() -> void:
	bajas += 1
	cadena += 1
	cadena_t = 1.6
	cadena_max = maxi(cadena_max, cadena)
	if cadena >= 5:
		puntos += 10 * cadena
	if furia_t <= 0.0:
		furia = minf(100.0, furia + 0.8)
	if nave == "carronero" and bajas % 10 == 0 and aliados.size() < 3:
		var n := Modelos.instancia("despojo", 1.8)
		if nodo != null:
			nodo.get_parent().add_child(n)
		aliados.append({"pos": pos + Vector2(0, 30), "t": 10.0, "cd": 0.2, "nodo": n})
		juego.efectos.corrosion(pos + Vector2(0, 30), 40.0)


# ================================================================ injertos

func tomar_injerto(tipo: String) -> void:
	injertos_tomados += 1
	if injerto == tipo:
		injerto_nivel = mini(3, injerto_nivel + 1)
	else:
		_quitar_rayos_injerto()
		injerto = tipo
		injerto_nivel = 1
	_montar_injerto()
	Sfx.play("injerto")


func perder_injerto() -> void:
	_quitar_rayos_injerto()
	injerto = ""
	injerto_nivel = 0
	_montar_injerto()


func _disparar_injerto(_dt: float) -> void:
	var L := injerto_nivel
	var c: Color = INJERTO_COLOR[injerto]
	match injerto:
		"solar":
			if _cd_inj <= 0.0:
				_cd_inj = 1.1 - 0.2 * L
				for lado in ([0.0] if L < 3 else [-1.0, 1.0]):
					_bala(pos + Vector2(lado * 20.0, -20), ARRIBA, 820.0, Balas.LANZA, Color(c.r, c.g, c.b, 0.9), 9.0, 9.0 + 4.0 * L, 6)
		"marchito":
			if _cd_inj <= 0.0:
				_cd_inj = 0.5
				for k in 1 + L:
					var i := _bala(pos + Vector2(0, 8), ARRIBA + PI * 0.5 * (1 if k % 2 == 0 else -1) * 0.8, 420.0, Balas.GLOBO, Color(c.r, c.g, c.b, 0.75), 5.0, 2.2)
					if i >= 0:
						juego.balas.jug.comp[i] = Balas.BUSCA
						juego.balas.jug.a1[i] = 6.0
						juego.balas.jug.a2[i] = 8.0
		"brote":
			if _cd_inj <= 0.0:
				_cd_inj = 0.22
				for k in 2 + L:
					var a := PI * 0.5 + (k - (1 + L) * 0.5) * 0.35
					_bala(pos + Vector2(0, 10), a + PI * (0.0 if k % 2 == 0 else 0.0) - PI * 0.5 * (1 if k % 2 == 0 else -1), 700.0,
						Balas.ESPINA, Color(c.r, c.g, c.b, 0.7), 3.2, 1.3)
		"jade":
			if _cd_inj <= 0.0:
				_cd_inj = 0.75
				var desde := pos + Vector2(0, -16)
				var tocados: Array = []
				for salto in 1 + L:
					var b: Dictionary = juego.enemigo_cercano_excepto(desde, 360.0 if salto == 0 else 200.0, tocados)
					if b.is_empty():
						break
					var p: Vector2 = b["pos"]
					var r: Dictionary = juego.rayos.nuevo(desde, (p - desde).angle(), desde.distance_to(p), 4.0, c, 0.0, 0.15, false)
					r["dps"] = (7.0 + 3.0 * L) / 0.15
					r["dueno"] = idx
					tocados.append(b["obj"])
					desde = p
		"cristal":
			if _rayos_inj.is_empty():
				for lado in [-1.0, 1.0]:
					_rayos_inj.append(_rayo_propio(pos, ARRIBA + lado * 0.42, 3.0 + L, 16.0 + 10.0 * L, c))
			for k in _rayos_inj.size():
				var lado2 := -1.0 if k == 0 else 1.0
				_rayos_inj[k]["o"] = pos + Vector2(lado2 * 14.0, -8)


# ================================================================ furia

## La bomba: la superarma de la raza. Borra todas las balas enemigas (en fichas), daña todo lo
## que hay en pantalla, da invulnerabilidad y deja el efecto propio de la raza. Mejora BOMBA:
## recarga más corta y más radio/duración.
func activar_furia() -> void:
	furia = 0.0
	bombas_nivel += 1
	var kb := 1.0 + 0.15 * float(mejoras["bomba"])
	furia_t = (3.0 if raza != "imperio" or nave == "heraldo" else 3.5) * kb
	invul = maxf(invul, furia_t + 0.5)
	_furia_tick = 0.0
	Sfx.play("furia")
	juego.sacudir(12.0)
	match raza:
		"imperio":
			var ancho := minf((0.13 if nave == "heraldo" else 0.16) * kb, 0.18) * GR.ANCHO / 2.2
			_rayo_furia = juego.rayos.nuevo(pos + Vector2(0, -30), ARRIBA, 1000.0, ancho, Color(1.0, 0.7, 0.25), 0.25, -1.0, false)
			_rayo_furia["dps"] = 320.0
			_rayo_furia["dueno"] = idx
			_rayo_furia["estilo"] = "solar"
			_rayo_furia["cancela"] = true
			_rayo_furia["sigue_j"] = self
			_rayo_furia["off"] = Vector2(0, -30)
			# contra jefes, la columna quita ~12 % de la fase en toda su duración
			_rayo_furia["jefe_frac"] = 0.12 / furia_t
		"marchitos":
			# Marea de la cripta: las balas enemigas se vuelven serpientes aliadas
			var b: Balas = juego.balas
			var n := b.ene.n
			var hechas := 0
			for i in n:
				if hechas >= 400:
					break
				var j := b.del_jugador(b.ene.pos[i], Vector2.from_angle(randf() * TAU) * 260.0, Balas.GLOBO, Color(0.68, 0.3, 1.0, 0.7), 5.0, 3.0, idx)
				if j >= 0:
					b.jug.comp[j] = Balas.BUSCA
					b.jug.a1[j] = 7.0
					b.jug.a2[j] = 6.0
					b.jug.vida[j] = 3.5
					hechas += 1
			b.ene.vaciar()
			juego.rayos.vaciar(true)
			if nave == "osario":
				juego.corroer_todos(5, idx)
			furia_t = 0.8 * kb
		"brotes":
			if cargas() < ESCUDO_TOPE:
				savia_escudo = 1
	juego.bomba(self, kb)


func _paso_furia(dt: float) -> void:
	furia_t -= dt
	match raza:
		"imperio":
			if not _rayo_furia.is_empty():
				_rayo_furia["o"] = pos + Vector2(0, -30)
				var w: float = float(_rayo_furia["ancho"]) * 2.2
				# la onda de gas que sale a los lados barre las balas (más ancha que el rayo)
				juego.balas.cancelar_rect(Rect2(pos.x - w * 1.4, 0, w * 2.8, pos.y))
				var part2: Particulas = juego.particulas
				if part2 != null:
					# brasas finas que salen de los bordes de la columna y suben con ella: el ancho que barre
					# se lee sin levantar paredes de gas que tapen al jefe
					for s2 in [-1.0, 1.0]:
						for k2 in 2:
							part2.chispa(Vector2(pos.x + s2 * w * randf_range(0.35, 0.5), randf_range(0.0, pos.y - 40.0)),
								Vector2(s2 * randf_range(60.0, 190.0), -randf_range(260.0, 520.0)), randf_range(5.0, 10.0),
								Color(1.0, 0.62, 0.2), randf_range(0.25, 0.5))
				# se adelgaza al final y se apaga con brasas
				if furia_t < 0.5:
					_rayo_furia["ancho"] = float(_rayo_furia["ancho"]) * (1.0 - dt * 3.0)
					if part2 != null:
						part2.chispa(Vector2(pos.x + randf_range(-w * 0.3, w * 0.3), randf_range(0, pos.y)), Vector2(randf_range(-40, 40), 120), 8.0,
							Color(1.0, 0.5, 0.15), 0.5)
			if furia_t <= 0.0 and not _rayo_furia.is_empty():
				_rayo_furia["vivo"] = false
				_rayo_furia = {}
		"marchitos":
			if randf() < 0.6:
				juego.efectos.corrosion(Vector2(randf_range(0, GR.ANCHO), randf_range(0, GR.ALTO)), 90.0)
		"brotes":
			_furia_tick -= dt
			var kb := 1.0 + 0.15 * float(mejoras["bomba"])
			var total := 3.0 * kb
			var k := 1.0 - furia_t / total
			var radio := lerpf(60.0, 420.0 if nave == "semilla" else 520.0, k) * kb
			juego.balas.cancelar(pos, radio)
			if _furia_tick <= 0.0:
				_furia_tick = 0.25
				var n := 36 if nave == "semilla" else 48
				var off := randf() * TAU
				for i in n:
					_bala(pos, off + TAU * i / n, 620.0, Balas.ESPINA, Color(1.0, 0.3, 0.45, 0.8), 4.0, 4.0, 2)
				pass


# ================================================================ golpes y roce

## Golpe de una bala, rayo o choque con `dano` puntos de casco. Devuelve lo que pasó: "nada",
## "escudo", "casco" (bajó el casco), "vida" (se vació: pierde una vida y vuelve) o "fuera".
## Con el casco lleno nunca se muere de un solo golpe.
func golpear(dano := 18.0) -> String:
	if vivo and esquiva_t > 0.0:
		rozar()                     # atravesar una bala esquivando cuenta como roce
		return "nada"
	if not vivo or invul > 0.0 or juego.invencible:
		return "nada"
	if asistido and furia >= 100.0:
		activar_furia()
		return "escudo"
	# todo golpe que llega reinicia la recarga del escudo
	escudo_t = 0.0
	if savia_escudo > 0:
		# la savia va por fuera: se gasta primero
		savia_escudo = 0
		invul = _invul_golpe()
		Sfx.play("escudo")
		return "escudo"
	if escudo > 0:
		escudo -= 1
		invul = _invul_golpe()
		Sfx.play("escudo")
		return "escudo"
	# APOYO protege: después del escudo, un acompañante se pone en medio y se pierde (estalla
	# donde estaba y su ficha queda flotando para recuperarla). Como mucho uno cada 12 s.
	if int(mejoras["apoyo"]) > 0 and not drones.is_empty() and _apoyo_cd <= 0.0:
		var dr: Dictionary = drones[drones.size() - 1]
		var pd := _pos_dron(dr)
		mejoras["apoyo"] = int(mejoras["apoyo"]) - 1
		_crear_drones()
		_apoyo_cd = APOYO_CD * (0.5 if asistido else 1.0)
		invul = _invul_golpe()
		Sfx.play("escudo")
		juego.sacudir(2.0)
		juego.efectos.explosion(pd, 40.0, raza, false)
		juego.soltar_mejora("apoyo", pd)
		return "apoyo"
	var d := dano
	if casco >= casco_max - 0.01:
		d = minf(d, casco_max - 1.0)
	golpes_nivel += 1
	golpe_t = 0.0
	_flash = 1.0
	casco -= d
	mult = maxf(1.0, mult * 0.7)
	if casco > 0.0:
		invul = _invul_golpe()
		Sfx.play("golpe")
		juego.sacudir(3.0)
		if juego.particulas != null:
			juego.particulas.impacto(pos, GR.COLOR[raza][0], 1.2, Vector2(0, 1))
		return "casco"
	# se vació el casco: pierde una vida, el injerto y un nivel de mejora; vuelve con el casco lleno
	vidas -= 1
	muertes += 1
	mult = 1.0
	cadena = 0
	if injerto != "":
		perder_injerto()
	perder_mejora()
	rango = maxi(0, rango - 1)
	colores.clear()
	_cortar_fusion()
	Sfx.play("boom_grande")
	juego.efectos.explosion(pos, 70.0, raza, true)
	juego.sacudir(10.0)
	_apagar_rayos()
	furia_t = 0.0
	if vidas <= 0:
		vivo = false
		casco = 0.0
		for a in aliados:
			if is_instance_valid(a["nodo"]):
				a["nodo"].queue_free()
		aliados.clear()
		return "fuera"
	pos = Vector2(clampf(pos.x, 80, GR.ANCHO - 80), 760)
	invul = 2.5
	casco = casco_max
	casco_vis = casco_max
	esquiva_cargas = ESQUIVA_CARGAS
	escudo = mini(1, escudo_max())
	return "vida"


## Reparación que sueltan los enemigos grandes
func reparar(n: float) -> void:
	casco = minf(casco_max, casco + n)
	casco_vis = maxf(casco_vis, casco)


func casco_frac() -> float:
	return clampf(casco / casco_max, 0.0, 1.0)


func _paso_esquiva(dt: float, pide: bool, mv: Vector2) -> void:
	if esquiva_cargas < ESQUIVA_CARGAS:
		esquiva_recarga += dt / ESQUIVA_RECARGA
		if esquiva_recarga >= 1.0:
			esquiva_recarga = 0.0
			esquiva_cargas += 1
	if esquiva_t > 0.0:
		esquiva_t = maxf(0.0, esquiva_t - dt)
		_rastro_esquiva(false)
		if esquiva_t <= 0.0:
			_rastro_esquiva(true)
	if pide and not _esq_antes and esquiva_cargas > 0 and esquiva_t <= 0.0:
		esquiva_cargas -= 1
		esquivas += 1
		esquiva_t = ESQUIVA_T
		_esq_dir = mv.normalized() if mv.length() > 0.2 else Vector2(signf(_ultima_dir.x) if absf(_ultima_dir.x) > 0.1 else 1.0, 0.0)
		Sfx.play("roce")
		_rastro_esquiva(true)
	_esq_antes = pide


## Dibujo propio por raza: Imperio ráfaga dorada limpia · Marchitos sombra violeta que se deshace
## y reaparece · Brotes giro con esporas rojas
func _rastro_esquiva(estallido: bool) -> void:
	var part: Particulas = juego.particulas if juego != null else null
	if part == null:
		return
	var c: Color = GR.COLOR[raza][0]
	match raza:
		"imperio":
			# ráfaga dorada limpia: estela recta de gas dorado y chispas que quedan atrás
			for i in (4 if estallido else 2):
				part.gas(pos - _esq_dir * randf_range(0, 30), randf_range(36, 48), Color(1.0, 0.75, 0.25, 0.8), 0.3, -_esq_dir * 40.0, 0.5, 1.0)
				part.chispa(pos, -_esq_dir * randf_range(350, 550) + Vector2(randf_range(-50, 50), randf_range(-50, 50)), 26.0, Color(1.0, 0.88, 0.45), 0.22)
		"marchitos":
			var n := 6 if estallido else 1
			for i in n:
				part.gas(pos + Vector2(randf_range(-18, 18), randf_range(-18, 18)), randf_range(30, 46), Color(0.35, 0.08, 0.55, 0.7),
					randf_range(0.35, 0.55), Vector2.from_angle(randf() * TAU) * 40.0, 0.5, 1.4)
		_:
			for i in (5 if estallido else 2):
				var a := randf() * TAU
				part.espora(pos + Vector2.from_angle(a) * 20.0, randf_range(10, 16), Color(1.0, 0.25, 0.35), 0.5, Vector2.from_angle(a) * randf_range(80, 160))
	c = c


func _paso_casco(dt: float) -> void:
	golpe_t += dt
	_flash = maxf(0.0, _flash - dt * 5.0)
	# el trozo perdido se vacía con retardo
	if golpe_t > 0.45:
		casco_vis = move_toward(casco_vis, casco, casco_max * dt * 0.9)
	casco_vis = maxf(casco_vis, casco)
	if casco_frac() < PELIGRO:
		_alarma_t -= dt
		if _alarma_t <= 0.0:
			_alarma_t = 1.3
			Sfx.play("alarma")
		# humo y chispas que salen del casco
		var part: Particulas = juego.particulas if juego != null else null
		_humo_t -= dt
		if part != null and _humo_t <= 0.0:
			_humo_t = 0.07
			var o := pos + Vector2(randf_range(-14, 14), randf_range(-6, 16)) * ESC * 0.5
			part.gas(o, randf_range(16, 26), Color(0.16, 0.14, 0.14, 0.7), randf_range(0.6, 0.9), Vector2(randf_range(-20, 20), 90), 0.5, 1.6)
			if randf() < 0.35:
				part.chispa(o, Vector2.from_angle(randf() * TAU) * randf_range(150, 320), 10.0, GR.COLOR[raza][0], 0.25)


func rozar() -> void:
	roces += 1
	_sin_roce = 0.0
	if furia_t <= 0.0:
		furia = minf(100.0, furia + 1.2)
	mult = minf(8.0, mult + 0.03)
	puntos += int(10.0 * mult)
	if raza == "brotes" and savia_escudo < 1:
		savia += 0.012 if nave == "semilla" else 0.006


func sumar(p: int) -> void:
	puntos += int(p * mult)
	# vida extra cada 250.000 puntos
	while puntos >= _extra_sig:
		_extra_sig += 250000
		if vidas < vidas_max + 2:
			vidas += 1
			Sfx.play("injerto")


func subir_potencia() -> void:
	subir_mejora("arma")


## Recoge una ficha de mejora; en el máximo da puntos.
func subir_mejora(tipo: String) -> void:
	colores[tipo] = true
	if colores.size() >= MEJORAS.size():
		colores.clear()
		rango = mini(RANGO_MAX, rango + 1)
		_empezar_fusion()
		if juego != null and juego.bot != null and juego.manual:
			print("VUELTA  nave=%s  nivel=%d  t_nivel=%.0fs  t=%.0fs  rango=%d" % [nave, juego.num, juego.t_nivel, juego.t_total, rango])
	if int(mejoras[tipo]) >= MEJORA_MAX:
		sumar(2000)
		return
	mejoras[tipo] = int(mejoras[tipo]) + 1
	_barrido = 0.0                    # la nave lo muestra: energía que recorre el casco
	match tipo:
		"apoyo":
			_crear_drones()
		"escudo":
			if cargas() < ESCUDO_TOPE:
				escudo = mini(escudo + 1, escudo_max())
		"bomba":
			furia = minf(100.0, furia + 15.0)


## Al perder una vida se cae un nivel de la mejora más alta; queda flotando para recuperarla.
func perder_mejora() -> String:
	var mejor := ""
	var nv := 0
	for t in MEJORAS:
		if int(mejoras[t]) > nv:
			nv = int(mejoras[t])
			mejor = t
	if mejor == "":
		return ""
	mejoras[mejor] = nv - 1
	if mejor == "apoyo":
		_crear_drones()
	if mejor == "escudo":
		escudo = mini(escudo, escudo_max())
	if juego != null and juego.has_method("soltar_mejora"):
		juego.soltar_mejora(mejor, pos + Vector2(0, -90))
	return mejor


func revivir() -> void:
	vivo = true
	vidas = maxi(2, vidas_max / 2)
	casco = casco_max
	casco_vis = casco_max
	invul = 3.0
	pos = Vector2(GR.ANCHO * 0.5, 760)
