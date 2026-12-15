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
## ESCUDO visible: una cáscara lisa por carga (1, 2 o 3 capas concéntricas), hecha con el contorno
## de la nave visto desde arriba (radios por ángulo, suavizados) y cerrada en una lente. Vive fuera
## de `nodo`: no parpadea con la invulnerabilidad.
var _escudo_raiz: Node3D
var _capas: Array = []            # MeshInstance3D por capa
var _capa_st: Array = []          # por capa: {grieta (-1 = nada, 0..1 se rompe), forma, brillo}
var _cmat: ShaderMaterial
var _cargas_antes := 0
static var _lentes := {}          # nave → ArrayMesh de la lente (se calcula una vez)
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
var nubes: Array = []              # Osario rango 4: nubes corrosivas de los misiles {p, t, tic}
var trenza: Array = []             # Osario rango 3+: tramos de los dos rayos trenzados (solo dibujo)
## Osario: el rayo pegado a la misma unidad sube de etapa y al llegar al ciclo descarga y empieza otra vez
var os_pegado := 0.0              # segundos pegado a la misma unidad
var os_descargas := 0
var _os_suelto := 0.0
var _os_blanco = null             # Enemigo
var _os_pz := -1                  # pieza (-1 = cuerpo)
var _os_fase := 0.0
var _rayo_furia: Dictionary = {}
var _rayos_inj: Array = []
var _sin_roce := 0.0
var _furia_tick := 0.0
var _vainas: Array = []
var _savia: Array = []            # Brotes: rayos de savia sostenidos, uno por boca (savia_bocas)
var _savia_ramas: Array = []      # rango 2+: ramas desde el blanco hacia otra unidad cercana
var _savia_junta := 0.0           # 0 abiertos .. 1 juntos (foco)
var _savia_flor := 0.0            # rango 4: segundos hasta el próximo estallido de espinas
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
	# escudo: capas lisas que siguen el contorno de la nave (cristal, hueso o savia según la raza)
	_cmat = ShaderMaterial.new()
	_cmat.shader = load("res://shaders/cascara.gdshader")
	_cmat.render_priority = 1
	var cc: Array = CASCARA[raza]
	_cmat.set_shader_parameter("color", cc[0])
	_cmat.set_shader_parameter("color2", cc[1])
	_cmat.set_shader_parameter("raza", ["imperio", "marchitos", "brotes"].find(raza))
	_escudo_raiz = Node3D.new()
	padre.add_child(_escudo_raiz)
	var lente := _lente(nave, float(cfg["tam"]))
	for i in ESCUDO_TOPE:
		var mi := MeshInstance3D.new()
		mi.mesh = lente
		mi.material_override = _cmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3(1.0 + 0.16 * i, 1.0 + 0.1 * i, 1.0 + 0.12 * i)
		mi.set_instance_shader_parameter("semilla", float(i) * 0.37 + float(idx) * 0.11)
		mi.visible = false
		_escudo_raiz.add_child(mi)
		_capas.append(mi)
		_capa_st.append({"grieta": -1.0, "forma": 0.0, "brillo": 0.0})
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
	# tras un golpe la nave nunca desaparece: late teñida mientras es invulnerable
	nodo.visible = vivo
	var late_invul := 0.3 if invul > 0.0 and furia_t <= 0.0 and fmod(t, 0.16) < 0.08 else 0.0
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
		_capa.set_shader_parameter("flash", maxf(_flash * 0.35, late_invul))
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
	if _escudo_raiz != null and is_instance_valid(_escudo_raiz):
		_escudo_raiz.queue_free()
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
	if not (disparando and (foco or nave == "osario")):
		_quitar_rayo_foco()
	if not (disparando and nave == "catedral" and rango >= 1):
		_quitar_haces_rango()
	if not (disparando and not foco and nave == "heraldo" and rango >= 4) and not _haz_heraldo.is_empty():
		_haz_heraldo["vivo"] = false
		_haz_heraldo = {}
	_paso_trenza(dt)
	if not disparando:
		_quitar_savia()
	_paso_estallidos()
	if disparando and injerto != "":
		_disparar_injerto(dt)
	else:
		_quitar_rayos_injerto()
	_paso_vainas(dt)
	_paso_drones(dt)
	_paso_aliados(dt)


func _apagar_rayos() -> void:
	_quitar_rayo_foco()
	_quitar_savia()
	_quitar_rayos_injerto()
	_quitar_haces_rango()
	if not _haz_heraldo.is_empty():
		_haz_heraldo["vivo"] = false
		_haz_heraldo = {}
	for tz in _trenza:
		tz["r"]["vivo"] = false
		for tr in tz.get("tramos", []):
			tr["vivo"] = false
	_trenza.clear()
	_serp = {}
	if not _rayo_furia.is_empty():
		_rayo_furia["vivo"] = false
		_rayo_furia = {}


func _quitar_rayo_foco() -> void:
	if not _rayo_foco.is_empty():
		_rayo_foco["vivo"] = false
		_rayo_foco = {}
	_quitar_trenza()
	os_pegado = 0.0
	_os_blanco = null
	_os_pz = -1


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


func _bala(p: Vector2, ang: float, v: float, forma: int, c: Color, radio: float, dano: float, perfora := 1, boca := true) -> int:
	# naves grandes: las bocas se separan y los disparos engordan, pero translúcidos
	var q := pos + (p - pos) * ESC
	juego.balas.nivel_actual = float(mejoras["arma"])
	# boca encendida un instante (una por boca)
	var off := q - pos
	var nueva := boca
	for b in (_bocas if boca else []):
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
						var hr := _rayo_propio(pos, ARRIBA, 3.6 + 0.6 * R2, 18.0 + 5.0 * R2, Color(1.0, 0.72, 0.3))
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
			_carronero()
		"osario":
			_osario(dt)
		"semilla":
			# dos rayos de savia a los lados (con foco se juntan en uno ancho) y abanico de espinas
			_paso_savia(dt)
			if _cd <= 0.0:
				_cd = 0.075
				_volea += 1
				var n2 := 3 + 2 * int((P + 1) / 2)          # 5, 5, 7, 7, 9: menos espinas y más grandes
				var ab := deg_to_rad(64.0 if not foco else 7.0)
				var d_esp := ESPINA_SEMILLA * (3.0 + 2.0 * P) / n2 * k_rango()
				for k in n2:
					var a2 := ARRIBA + (0.0 if n2 == 1 else lerpf(-ab * 0.5, ab * 0.5, float(k) / (n2 - 1)))
					var c3 := Color(1.0, 0.25, 0.2, 0.5) if (k + _volea) % 3 != 0 else Color(1.0, 0.42, 0.65, 0.5)
					_bala(pos + Vector2(0, -12), a2 + randf_range(-0.02, 0.02), 980.0, Balas.ESPINA, c3, 4.0, d_esp)
				Sfx.play("tiro_brotes")
		"tronco":
			# tres rayos gruesos desde el casco (con foco convergen en un punto), espinas y vainas
			_paso_savia(dt)
			if _cd <= 0.0:
				_cd = 0.16
				var puntos_casco := [Vector2(-22, -4), Vector2(0, -26), Vector2(22, -4)]
				var foco_p := pos + Vector2(0, -220)
				for pc in puntos_casco:
					var o6: Vector2 = pos + pc
					var a3: float = ARRIBA + (pc.x * 0.008) if not foco else (foco_p - o6).angle()
					for k in 3:
						_bala(o6 + Vector2.from_angle(a3) * k * 14.0, a3, 900.0, Balas.ESPINA, Color(1.0, 0.22, 0.18, 0.75), 4.0, ESPINA_TRONCO * (1.4 + 0.25 * P) * k_rango())
				_volea += 1
				Sfx.play("tiro_brotes")
			if _cd3 <= 0.0:
				_cd3 = maxf(0.6, 1.3 - 0.12 * P)
				_vainas.append({"pos": pos + Vector2(0, -20), "vel": Vector2(randf_range(-40, 40), -380), "t": 0.0})


# ================================================================ Marchitos

const VIOLETA := Color(0.62, 0.26, 1.0)
const LILA := Color(0.8, 0.55, 1.0)
const HUESO_C := Color(0.92, 0.86, 0.72)
const GAS_OSCURO := Color(0.16, 0.06, 0.24)
const OS_CICLO := 2.2             # s pegado a la misma unidad hasta la descarga
const OS_CICLO_FOCO := 1.8        # con Shift carga algo más rápido
const OS_ETAPA_K := [1.0, 1.55, 2.2, 3.0]   # daño por etapa (×dps base)
const OS_DESCARGA := 3.0          # golpe de la descarga (×dps base)
const OS_SUELTA := 0.25           # s sin tocarla antes de reiniciar


## dps base del rayo de Osario (etapa 0). Sube con ARMA y con el rango; el rango 3 trenza otro rayo.
func os_dps_base() -> float:
	return (34.0 + 7.0 * potencia) * (1.0 + 0.1 * rango + (0.2 if rango >= 3 else 0.0))


func os_ciclo() -> float:
	return OS_CICLO_FOCO if foco else OS_CICLO


func os_etapa() -> int:
	return mini(3, int(os_pegado / os_ciclo() * 4.0))


## Golpe de la descarga sobre la unidad pegada.
func os_golpe_descarga() -> float:
	return os_dps_base() * OS_DESCARGA


func _osario(dt: float) -> void:
	var o := pos + Vector2(0, -36) * ESC * 0.55            # delante del cráneo de la proa
	if _rayo_foco.is_empty() or not _rayo_foco["vivo"]:
		_rayo_foco = _rayo_propio(o, ARRIBA, 6.0, os_dps_base(), VIOLETA)
		_rayo_foco["estilo"] = "marchito"
		_rayo_foco["primero"] = true
		_rayo_foco["corr"] = 2.0
		Sfx.play("rayo")
	# lo que tocó en el paso anterior (lo deja Juego._rayo_primero)
	var b = _rayo_foco.get("blanco", null)
	var bpz := int(_rayo_foco.get("blanco_pz", -1))
	var vale: bool = b != null and not b.muerto and b.muriendo < 0.0
	if vale and b == _os_blanco and bpz == _os_pz:
		os_pegado += dt
		_os_suelto = 0.0
	elif vale:
		_os_blanco = b                   # otra unidad: empieza de cero
		_os_pz = bpz
		os_pegado = 0.0
		_os_suelto = 0.0
	else:
		_os_suelto += dt
		if _os_suelto > OS_SUELTA or (_os_blanco != null and (_os_blanco.muerto or _os_blanco.muriendo >= 0.0)):
			os_pegado = 0.0
			_os_blanco = null
			_os_pz = -1
	if os_pegado >= os_ciclo() and _os_blanco != null:
		_descarga_osario(_os_blanco, _rayo_foco.get("blanco_p", _os_blanco.pos))
		os_pegado = 0.0
	var et := os_etapa()
	var ke := float(et) / 3.0
	var w := (4.5 if foco else 6.0) * (1.0 + 0.35 * et) + 0.6 * rango
	_rayo_foco["ancho"] = w * ESC_BALA * 1.1
	_rayo_foco["dps"] = os_dps_base() * float(OS_ETAPA_K[et])
	_rayo_foco["carga"] = ke
	_rayo_foco["color"] = VIOLETA.lerp(LILA, ke * 0.45)
	_rayo_foco["o"] = o
	_rayo_foco["ang"] = ARRIBA
	# rango 3+: dos rayos, uno por costado del cráneo, que se trenzan con cruces amplios hasta el
	# blanco o el borde. En rango 3 el rayo del daño va oculto dentro de la trenza; en rango 4 se ve
	# como un tercer haz central grueso y suelta gas a los lados.
	_rayo_foco["oculto"] = rango == 3
	if rango >= 3:
		_os_fase += dt * (5.0 + 4.0 * ke)
		var d := o.y + 40.0
		if _rayo_foco.has("golpe_t") and juego.rayos.reloj - float(_rayo_foco["golpe_t"]) < 0.06:
			d = float(_rayo_foco["golpe_d"]) + 6.0
		_trenzar(o, d, w, ke)
		if rango >= 4:
			_rayo_foco["ancho"] = w * ESC_BALA * 1.35
			if juego.dibujar and randf() < 0.55:
				var lado := -1.0 if randf() < 0.5 else 1.0
				var q := o + Vector2(lado * (w * ESC_BALA * 1.3 + 6.0), -randf_range(60.0, d))
				juego.efectos.gas(q, randf_range(26, 40), Color(0.24, 0.09, 0.36), VIOLETA, 0.2, randf_range(0.5, 0.8),
					Vector2(lado * randf_range(40, 90), randf_range(-20, 10)), 0.5, 1.5, 0.4)
	else:
		_quitar_trenza()
	# la unidad se va corroyendo: gas oscuro y escamas de hueso que se desprenden, más con cada etapa
	if _os_blanco != null and juego.dibujar and os_pegado > 0.0:
		var pc: Vector2 = _rayo_foco.get("blanco_p", _os_blanco.pos)
		var rr: float = _os_blanco.r if _os_pz < 0 else float(_os_blanco.piezas[_os_pz]["r"])
		if randf() < 0.08 + 0.1 * et:
			juego.efectos.corrosion(pc + Vector2(randf_range(-rr, rr), randf_range(-rr, rr) * 0.5) * 0.6, rr * (0.6 + 0.25 * et))
		if et >= 1 and juego.particulas != null and randf() < 0.1 * et:
			juego.particulas.chispa(pc + Vector2(randf_range(-rr, rr) * 0.5, 0), Vector2(randf_range(-90, 90), randf_range(30, 140)), 7.0 + 2.0 * et, HUESO_C * 0.7, 0.4)
	_misiles_osario()


const TRENZA_TRAMOS := 30


func _quitar_trenza() -> void:
	for r in trenza:
		r["vivo"] = false
	trenza.clear()


## Dos hebras de tramos cortos (estilo marchito sin puntas) que nacen a los costados del cráneo y
## se cruzan en ondas que avanzan.
func _trenzar(o: Vector2, d: float, w: float, ke: float) -> void:
	if trenza.size() != 2 * TRENZA_TRAMOS or trenza.any(func(r) -> bool: return not r["vivo"]):
		_quitar_trenza()
		for k in 2 * TRENZA_TRAMOS:
			var r: Dictionary = juego.rayos.nuevo(o, ARRIBA, 10.0, 6.0, VIOLETA, 0.0, -1.0, false)
			r["estilo"] = "marchito"
			r["tramo"] = true
			r["dueno"] = idx
			trenza.append(r)
	var amp := 34.0 + 8.0 * ke
	var onda := 230.0
	var paso_s := d / TRENZA_TRAMOS
	for h in 2:
		var signo := 1.0 if h == 0 else -1.0
		var ant := _punto_trenza(o, 0.0, signo, amp, onda)
		for i in TRENZA_TRAMOS:
			var s1 := paso_s * (i + 1)
			var sig := _punto_trenza(o, s1, signo, amp, onda)
			var r: Dictionary = trenza[h * TRENZA_TRAMOS + i]
			r["o"] = ant
			r["ang"] = (sig - ant).angle()
			r["largo"] = ant.distance_to(sig) + 3.0
			r["ancho"] = w * ESC_BALA * 0.62
			r["carga"] = ke
			r["color"] = VIOLETA if h == 0 else VIOLETA.lerp(HUESO_C, 0.3 + 0.15 * ke)
			r["sem"] = paso_s * i / 60.0 / 31.0          # el ruido sigue de un tramo al otro
			ant = sig


func _punto_trenza(o: Vector2, s: float, signo: float, amp: float, onda: float) -> Vector2:
	var fase := (TAU * s / onda - _os_fase) * clampf(s / 90.0, 0.0, 1.0)
	return o + Vector2(signo * amp * cos(fase), -s)


## Misiles de hueso: en pares desde los costados, salen con peso, buscan con giro suave y revientan
## en corrosión. Rango 1+: dos pares.
func _misiles_osario() -> void:
	if _cd > 0.0:
		return
	var P := potencia
	_cd = maxf(0.4, 0.62 - 0.045 * P)
	var pares := 2 if rango >= 1 else 1
	var dano := (6.0 + 1.3 * P) * (1.0 + 0.1 * rango)
	for k in pares:
		for lado in [-1.0, 1.0]:
			var off := Vector2(lado * (24.0 + 9.0 * k), 2.0 + 5.0 * k)
			var a: float = ARRIBA + lado * (0.6 + 0.3 * k)
			var i := _bala(pos + off, a, 220.0 - 30.0 * k, Balas.HUESO, Color(0.6, 0.27, 1.0, 0.9), 10.0 if rango >= 4 else 7.5, dano, 1, false)
			if i >= 0:
				var p: Balas.Pool = juego.balas.jug
				p.comp[i] = Balas.BUSCA
				p.a1[i] = 2.2
				p.a2[i] = 0.0
				p.vida[i] = 3.2
				p.acc[i] = 1.5
				p.est[i] = 3 if rango >= 4 else 1
	Sfx.play("tiro_marchitos")


## Descarga del ciclo de Osario: golpe fuerte a la unidad pegada. Rango 2+: salta a 2 cercanas.
## Rango 4: abre una grieta que corroe todo alrededor.
func _descarga_osario(e, p: Vector2) -> void:
	os_descargas += 1
	var golpe: float = os_golpe_descarga() * float(juego.fuerza)
	e.recibir(golpe * (juego._k_jefe(idx) if e.jefe else 1.0), p, idx, 0.0)
	e.corroer(2, os_dps_base() * 0.1, idx)
	_vfx_descarga(p, 1.0)
	juego.sacudir(2.0 + 0.5 * rango)
	Sfx.play("boom")
	if rango >= 2:
		var fuera: Array = [e]
		for k in 2:
			var c: Dictionary = juego.enemigo_cercano_excepto(p, 300.0, fuera)
			if c.is_empty():
				break
			var e2 = c["obj"]
			fuera.append(e2)
			e2.recibir(golpe * 0.5 * (juego._k_jefe(idx) if e2.jefe else 1.0), e2.pos, idx, 0.0)
			e2.corroer(1, os_dps_base() * 0.1, idx)
			var r: Dictionary = juego.rayos.nuevo(p, (e2.pos - p).angle(), p.distance_to(e2.pos), 15.0, VIOLETA, 0.0, 0.28, false)
			r["estilo"] = "marchito"
			r["carga"] = 0.8
			_vfx_descarga(e2.pos, 0.55)
	if rango >= 4:
		for e3 in juego.enemigos:
			if e3.muerto or e3.muriendo >= 0.0 or not e3.toca(p, 210.0):
				continue
			e3.recibir(golpe * 0.35 * (juego._k_jefe(idx) if e3.jefe else 1.0), e3.pos, idx, 0.0)
			e3.corroer(3, os_dps_base() * 0.2, idx)
		_vfx_grieta(p)


## Golpe de la descarga: gas corrosivo que se abre en bocanadas irregulares y astillas de hueso.
func _vfx_descarga(p: Vector2, k: float) -> void:
	if not juego.dibujar:
		return
	for i in int(3 * k) + 1:
		var off := Vector2.from_angle(randf() * TAU) * randf() * 24.0 * k
		juego.efectos.gas(p + off, randf_range(55, 85) * k, GAS_OSCURO, VIOLETA, 0.45, randf_range(0.7, 1.1), off * 2.0 + Vector2(0, -20), 0.6, 1.6, 0.6)
	for i in int(5 * k):
		var a := randf() * TAU
		juego.efectos.gas(p + Vector2.from_angle(a) * randf() * 20.0, randf_range(30, 46) * k, Color(0.3, 0.12, 0.46), VIOLETA, 0.2, randf_range(0.5, 0.8),
			Vector2.from_angle(a) * randf_range(80, 220) * k, 0.7, 1.4, 0.55)
	if juego.particulas != null:
		for i in int(7 * k):
			juego.particulas.chispa(p, Vector2.from_angle(randf() * TAU) * randf_range(200, 420), randf_range(9, 16), HUESO_C * 0.75, randf_range(0.25, 0.45))


## Grieta del rango 4: brazos quebrados que se ramifican desde el golpe. Cada tramo es una fisura de
## gas violeta (rayo marchito corto que se adelgaza) con humo oscuro encima.
func _vfx_grieta(p: Vector2) -> void:
	var brazos := 4
	var a0 := randf() * TAU
	for bz in brazos:
		_rama_grieta(p, a0 + TAU * bz / brazos + randf_range(-0.4, 0.4), 7, 34.0, 11.0, true)


func _rama_grieta(p: Vector2, a: float, tramos: int, largo: float, ancho: float, ramifica: bool) -> void:
	var q := p
	for s in tramos:
		a += randf_range(-0.55, 0.55)
		var l := largo * randf_range(0.8, 1.2)
		var w := ancho * (1.0 - float(s) / tramos * 0.6)
		var r: Dictionary = juego.rayos.nuevo(q, a, l + 2.0, w, VIOLETA, 0.0, 0.7 + 0.05 * (tramos - s), false)
		r["estilo"] = "marchito"
		r["tramo"] = true
		r["carga"] = 0.6
		if juego.dibujar and s % 2 == 0:
			juego.efectos.gas(q, randf_range(30, 44), GAS_OSCURO, VIOLETA, 0.4, randf_range(0.9, 1.3), Vector2(0, -8), 0.5, 0.9, 0.5)
		q += Vector2.from_angle(a) * l
		if ramifica and s >= 2 and s < tramos - 1 and randf() < 0.45:
			_rama_grieta(q, a + (0.9 if randf() < 0.5 else -0.9), 3, largo * 0.8, w * 0.7, false)


## Carroñero: serpientes. Cada serpiente es una fila de vértebras que siguen la misma onda (cabeza
## grande, cola fina), así se lee como un cuerpo con dirección. El rango cambia la silueta:
## 0 una · 1 dos que se cruzan · 2 tres, la central más gruesa · 3 más colmillos que buscan ·
## 4 la central es una serpiente grande de hueso que atraviesa y deja corrosión.
const SERP_PASO := 0.03           # s entre vértebras
## daño por vértebra según el rango: reparte para que cada rango pegue más que el anterior sin que el
## rango 4 (que atraviesa) se dispare
const SERP_DANO := [1.36, 0.94, 0.79, 0.85, 0.36]
var _serp: Dictionary = {}        # serpiente que está saliendo {k, n, ang, t}
var serpientes := 0


func _hebras_carronero() -> Array:
	match rango:
		0: return [{"amp": 24.0, "fase": 0.0, "rk": 1.0}]
		1: return [{"amp": 28.0, "fase": 0.0, "rk": 1.0}, {"amp": 28.0, "fase": PI, "rk": 1.0}]
		2, 3: return [{"amp": 30.0, "fase": 0.0, "rk": 0.9}, {"amp": 30.0, "fase": PI, "rk": 0.9}, {"amp": 9.0, "fase": PI * 0.5, "rk": 1.45}]
		_: return [{"amp": 32.0, "fase": 0.0, "rk": 0.9}, {"amp": 32.0, "fase": PI, "rk": 0.9},
			{"amp": 14.0, "fase": PI * 0.5, "rk": 1.95, "hueso": true}]


func _carronero() -> void:
	var P := potencia
	if _serp.is_empty():
		if _cd > 0.0:
			return
		var n := int((6 + P) * 1.5)
		_cd = n * SERP_PASO + 0.11
		var ang := ARRIBA
		if not foco:
			var bl: Vector2 = juego.enemigo_cercano(pos, 650.0)
			if bl.x != INF and bl.y < pos.y - 60.0:
				ang = clampf((bl - pos).angle(), ARRIBA - 0.3, ARRIBA + 0.3)
		_serp = {"k": 0, "n": n, "ang": ang, "t": 0.0}
		serpientes += 1
		Sfx.play("tiro_marchitos")
		# rango 3+: un par de colmillos de hueso que buscan, cada dos serpientes
		if rango >= 3 and serpientes % 2 == 0:
			for lado in [-1.0, 1.0]:
				var j := _bala(pos + Vector2(lado * 12.0, -2), ARRIBA + lado * 0.7, 260.0, Balas.HUESO, Color(0.66, 0.3, 1.0, 0.85), 4.5, (5.0 + P) * (1.0 + 0.1 * rango), 1, false)
				if j >= 0:
					var q: Balas.Pool = juego.balas.jug
					q.comp[j] = Balas.BUSCA
					q.a1[j] = 3.0
					q.vida[j] = 3.0
					q.acc[j] = 1.5
					q.est[j] = 1
	_serp["t"] = float(_serp["t"]) - GR.PASO
	if float(_serp["t"]) > 0.0:
		return
	_serp["t"] = SERP_PASO
	var k := int(_serp["k"])
	var n2 := int(_serp["n"])
	var u := float(k) / float(maxi(1, n2 - 1))       # 0 cabeza .. 1 cola
	var ang2: float = _serp["ang"]
	var kr: float = SERP_DANO[rango] * (1.0 + 0.15 * (P - 1))
	for h in _hebras_carronero():
		var hueso: bool = h.get("hueso", false)
		var rk: float = h["rk"]
		var rad := 5.2 * rk * lerpf(1.3, 0.6, u)
		var forma := Balas.HUESO if hueso and k == 0 else Balas.VERTEBRA
		var c := Color(0.62, 0.28, 1.0, 0.6) if not hueso else Color(0.58, 0.3, 0.92, 0.48)
		var dano := 2.3 / 1.5 * rk * kr * (1.25 if hueso else 1.0)
		var i := _bala(pos + Vector2(0, -16), ang2, 720.0 if foco else 620.0, forma, c, rad, dano, 3 if hueso else 1, k == 0)
		if i >= 0:
			var p: Balas.Pool = juego.balas.jug
			p.comp[i] = Balas.SENO
			p.a2[i] = float(h["amp"]) * (0.6 if foco else 1.0)
			p.a3[i] = float(h["fase"])
			p.acc[i] = (3.0 if hueso else (2.0 if foco else 1.0)) * (2.0 if rango >= 2 else 1.0)   # corrosión
			if hueso:
				p.est[i] = 2
	_serp["k"] = k + 1
	if k + 1 >= n2:
		_serp = {}


## Impactos que revientan (misiles de hueso, balas del Carroñero en rango 4) y estela de gas de los
## misiles propios.
func _paso_estallidos() -> void:
	if raza != "marchitos":
		return
	var b: Balas = juego.balas
	for x in b.estallidos:
		if int(x[1]) != idx:
			continue
		var q: Vector2 = x[0]
		var tipo := int(x[2])
		var grande := tipo == 1 or tipo == 3
		var radio := 54.0 if grande else 34.0
		if tipo == 3:
			radio = 70.0
			nubes.append({"p": q, "t": 1.1, "tic": 0.0})
			if juego.dibujar:
				for k in 5:
					var off := Vector2.from_angle(randf() * TAU) * randf() * 34.0
					juego.efectos.gas(q + off, randf_range(50, 75), Color(0.22, 0.08, 0.34), VIOLETA, 0.3, randf_range(1.0, 1.3), off * 0.8, 0.5, 1.3, 0.5)
		for e in juego.enemigos:
			if not e.muerto and e.muriendo < 0.0 and e.toca(q, radio):
				e.corroer(1, (4.0 + potencia) if grande else 3.0, idx)
		if juego.dibujar:
			if grande or randf() < 0.35:
				juego.efectos.corrosion(q, radio)
			if grande and juego.particulas != null:
				for k in 2:
					var a := randf() * TAU
					juego.efectos.gas(q, randf_range(24, 34), Color(0.3, 0.12, 0.46), VIOLETA, 0.2, 0.5, Vector2.from_angle(a) * randf_range(60, 140), 0.7, 1.3, 0.5)
				for k in 3:
					juego.particulas.chispa(q, Vector2.from_angle(randf() * TAU) * randf_range(160, 320), 8.0, HUESO_C * 0.7, 0.3)
	b.estallidos = b.estallidos.filter(func(x) -> bool: return int(x[1]) != idx)
	# nubes corrosivas de los misiles del rango 4 (~1 s): corroen lo que pasa por dentro
	var ni := 0
	while ni < nubes.size():
		var nb: Dictionary = nubes[ni]
		nb["t"] = float(nb["t"]) - GR.PASO
		nb["tic"] = float(nb["tic"]) - GR.PASO
		if float(nb["tic"]) <= 0.0:
			nb["tic"] = 0.25
			for e in juego.enemigos:
				if not e.muerto and e.muriendo < 0.0 and e.toca(nb["p"], 70.0):
					e.corroer(1, 3.0 + potencia, idx)
		if float(nb["t"]) <= 0.0:
			nubes.remove_at(ni)
		else:
			ni += 1
	if not juego.dibujar:
		return
	var p := b.jug
	for i in p.n:
		# estela de gas (humo mate, no luz): nace detrás de la cola y lejos de la nave
		if p.forma[i] == Balas.HUESO and p.due[i] == idx and p.edad[i] > 0.15 and randf() < 0.3:
			var dir := p.vel[i].normalized()
			juego.efectos.gas(p.pos[i] - dir * p.rad[i] * 5.0 + Vector2(randf_range(-4, 4), randf_range(-4, 4)), p.rad[i] * randf_range(2.2, 3.0),
				Color(0.2, 0.08, 0.3), VIOLETA, 0.25, randf_range(0.45, 0.7), -dir * 25.0, 0.3, 1.5, 0.4)


func _soltar_carga() -> void:
	if _carga < 0.3:
		return
	var k := _carga / 1.4
	var o := pos + Vector2(0, -34) * ESC * 0.55            # punta de la proa
	var R := rango
	var ancho := 8.0 + 9.0 * k
	var dps := (300.0 + 360.0 * k + 40.0 * potencia) * (1.0 + 0.05 * R)
	var cr := Color(1.0, 0.68, 0.2)
	# el rayo nace de la proa y la sigue mientras dura
	var r: Dictionary = juego.rayos.nuevo(o, ARRIBA, 1000.0, ancho, cr, 0.0, 0.5 if R >= 3 else 0.45, false)
	r["estilo"] = "solar"
	r["dps"] = dps * (1.1 if R >= 3 else 1.0)
	r["dueno"] = idx
	r["sigue_j"] = self
	r["off"] = o - pos
	if R >= 3:
		# haz trenzado doble: dos hebras doradas que se cruzan cada ~115 px a lo largo de la columna
		# (el rayo del daño va dentro, sin dibujarse)
		r["oculto"] = true
		_trenza.append({"r": r, "trenza": true, "t": 0.0, "k": k, "w": ancho * 0.75, "fase": 0.0, "tramos": []})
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
		# llamarada solar: la columna ancha sigue ardiendo pegada a la proa y se va apagando, con gas
		# solar que sube por ella
		var rl: Dictionary = juego.rayos.nuevo(o, ARRIBA, 1000.0, 13.0 + 8.0 * k, Color(1.0, 0.5, 0.12), 0.0, 2.2, false)
		rl["estilo"] = "solar"
		rl["dps"] = 25.0 + 25.0 * k
		rl["dueno"] = idx
		rl["sigue_j"] = self
		rl["off"] = o - pos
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


## Catedral rango 3+: las dos hebras del haz trenzado siguen a la proa; rango 4: la llamarada se
## adelgaza y el gas solar sube por la columna
const TRENZA_C := 28


func _paso_trenza(dt: float) -> void:
	var i := 0
	var part: Particulas = juego.particulas if juego != null and juego.dibujar else null
	while i < _trenza.size():
		var tz: Dictionary = _trenza[i]
		var r: Dictionary = tz["r"]
		if not r["vivo"]:
			for tr in tz.get("tramos", []):
				tr["vivo"] = false
			_trenza.remove_at(i)
			continue
		tz["t"] = float(tz["t"]) + dt
		var t := float(tz["t"])
		var o: Vector2 = pos + (r["off"] as Vector2)
		if tz.get("llama", false):
			var kk := clampf(t / 2.2, 0.0, 1.0)
			r["ancho"] = float(tz["a0"]) * (1.0 - 0.7 * kk)
			r["dps"] = float(r["dps"]) * (1.0 - dt * 0.35)
			if part != null:
				var w := float(r["ancho"]) * 2.2
				# gas solar que sube pegado a la columna (corto: no deja manchas por el campo)
				part.gas(Vector2(o.x + randf_range(-0.3, 0.3) * w, randf_range(20.0, o.y - 20.0)), w * randf_range(0.45, 0.75),
					Color(1.0, randf_range(0.5, 0.72), 0.2, 0.12 * (1.0 - kk)), randf_range(0.18, 0.28), Vector2(0, -randf_range(260, 420)), 0.5, 0.9)
				if randf() < 0.5:
					part.chispa(Vector2(o.x + randf_range(-0.4, 0.4) * w, randf_range(40.0, o.y)), Vector2(randf_range(-50, 50), -randf_range(160, 300)),
						randf_range(5.0, 9.0), Color(1.0, 0.6, 0.2), randf_range(0.25, 0.45))
		elif tz.get("trenza", false):
			_trenzar_solar(tz, o, dt)
		i += 1


func _trenzar_solar(tz: Dictionary, o: Vector2, dt: float) -> void:
	var tramos: Array = tz["tramos"]
	if tramos.is_empty():
		for k in 2 * TRENZA_C:
			var tr: Dictionary = juego.rayos.nuevo(o, ARRIBA, 10.0, 4.0, Color(1.0, 0.7, 0.25), 0.0, -1.0, false)
			tr["estilo"] = "solar"
			tr["tramo"] = true
			tr["dueno"] = idx
			tramos.append(tr)
	var t := float(tz["t"])
	var vida := clampf(t / 0.06, 0.0, 1.0) * clampf((0.5 - t) / 0.15, 0.0, 1.0)
	tz["fase"] = float(tz["fase"]) + dt * 7.0
	var d := maxf(o.y, 60.0)
	var paso_s := d / TRENZA_C
	var amp := 20.0 + 10.0 * float(tz["k"])
	for h in 2:
		var signo := 1.0 if h == 0 else -1.0
		var ant := _punto_trenza_solar(o, 0.0, signo, amp, float(tz["fase"]))
		for k2 in TRENZA_C:
			var sig := _punto_trenza_solar(o, paso_s * (k2 + 1), signo, amp, float(tz["fase"]))
			var tr: Dictionary = tramos[h * TRENZA_C + k2]
			tr["o"] = ant
			tr["ang"] = (sig - ant).angle()
			tr["largo"] = ant.distance_to(sig) + 3.0
			tr["ancho"] = float(tz["w"]) * maxf(vida, 0.05)
			tr["color"] = Color(1.0, 0.72, 0.28) if h == 0 else Color(1.0, 0.55, 0.16)
			tr["sem"] = paso_s * k2 / 60.0 / 31.0
			ant = sig


## Punto de una hebra: se cruzan cada media onda (~115 px), abriéndose desde la proa
func _punto_trenza_solar(o: Vector2, s: float, signo: float, amp: float, fase: float) -> Vector2:
	return o + Vector2(signo * amp * sin(TAU * s / 230.0 - fase) * clampf(s / 60.0, 0.0, 1.0), -s)


# ================================================================ escudo visible

## Lee los cambios de cargas: la capa perdida se resquebraja y se deshace en astillas (al quedarse
## sin ninguna, estalla); la próxima capa asoma por placas mientras se recarga y aparece al volver.
func _mirar_cascara(dt: float) -> void:
	if _capa_st.is_empty():
		return
	var c := mini(cargas(), ESCUDO_TOPE)
	if c < _cargas_antes:
		for i in range(c, mini(_cargas_antes, ESCUDO_TOPE)):
			_capa_st[i]["grieta"] = 0.0
		_astillas(c == 0)
	elif c > _cargas_antes:
		for i in range(_cargas_antes, c):
			_capa_st[i]["grieta"] = -1.0
			_capa_st[i]["brillo"] = 1.0
	_cargas_antes = c
	var rec := recarga_escudo()
	var prog := escudo_t / rec if rec > 0.0 else 0.0
	if raza == "brotes":
		prog = maxf(prog, savia)
	for i in _capa_st.size():
		var st: Dictionary = _capa_st[i]
		if float(st["grieta"]) >= 0.0:
			st["grieta"] = float(st["grieta"]) + dt / 0.6
			if float(st["grieta"]) >= 1.0:
				st["grieta"] = -1.0
		st["brillo"] = maxf(0.0, float(st["brillo"]) - dt * 2.0)
		if i < c:
			st["forma"] = 1.0
		elif i == c:
			st["forma"] = clampf((prog - 0.15) / 0.85, 0.0, 1.0)
		else:
			st["forma"] = 0.0


func _astillas(estalla: bool) -> void:
	var part: Particulas = juego.particulas if juego != null and juego.dibujar else null
	if part == null:
		return
	var cc: Array = CASCARA[raza]
	var r := float(cfg["tam"]) * 3.4
	for k in (18 if estalla else 8):
		var a := randf() * TAU
		var o := pos + Vector2(cos(a), sin(a) * 0.8) * r
		part.chispa(o, Vector2.from_angle(a) * randf_range(160.0, 340.0 if estalla else 240.0), randf_range(6.0, 12.0), Color(cc[0], 0.9), randf_range(0.18, 0.32))
	if estalla:
		for k in 6:
			var a2 := TAU * k / 6.0 + randf() * 0.5
			part.gas(pos + Vector2.from_angle(a2) * r, randf_range(9.0, 14.0), Color((cc[0] as Color).darkened(0.35), 0.22), 0.3, Vector2.from_angle(a2) * 200.0, 0.7, 0.8)


func _dibujar_cascara() -> void:
	if _escudo_raiz == null:
		return
	_escudo_raiz.visible = vivo
	if not vivo:
		return
	_escudo_raiz.position = nodo.position
	_escudo_raiz.rotation = Vector3(0.0, 0.0, modelo.rotation.z * 0.5 if modelo != null else 0.0)
	var c := mini(cargas(), ESCUDO_TOPE)
	for i in _capas.size():
		var mi: MeshInstance3D = _capas[i]
		var st: Dictionary = _capa_st[i]
		var gr := float(st["grieta"])
		var forma := float(st["forma"])
		var vis := i < c or gr >= 0.0 or (i == c and forma > 0.01)
		mi.visible = vis
		if not vis:
			continue
		var base := Vector3(1.0 + 0.16 * i, 1.0 + 0.1 * i, 1.0 + 0.12 * i)
		mi.scale = base * (1.0 + 0.3 * gr) if gr >= 0.0 else base
		mi.set_instance_shader_parameter("capa_k", 1.0 if (i < c or gr >= 0.0) else 0.55)
		mi.set_instance_shader_parameter("grieta", maxf(gr, 0.0) if gr >= 0.0 else 0.0)
		mi.set_instance_shader_parameter("forma", 1.0 if (i < c or gr >= 0.0) else forma)
		mi.set_instance_shader_parameter("brillo", float(st["brillo"]))


## Lente lisa del escudo de una nave: radios del contorno visto desde arriba por ángulo (máximo de
## los vértices, cerrado y suavizado), con margen, cerrada arriba y abajo como una lente.
static func _lente(clave: String, tam: float) -> ArrayMesh:
	var k := "%s_%.2f" % [clave, tam]
	if _lentes.has(k):
		return _lentes[k]
	var N := 72
	var radios := PackedFloat32Array()
	radios.resize(N)
	var raiz := Modelos.instancia(clave, tam)
	var pts := PackedVector3Array()
	for m in Modelos.mallas(raiz):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != raiz:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for sfc in mi.mesh.get_surface_count():
			var vs: PackedVector3Array = mi.mesh.surface_get_arrays(sfc)[Mesh.ARRAY_VERTEX]
			var paso := maxi(1, vs.size() / 3000)
			for i in range(0, vs.size(), paso):
				pts.append(xf * vs[i])
	raiz.free()
	var cx := 0.0
	var cz := 0.0
	var y0 := INF
	var y1 := -INF
	if pts.is_empty():
		pts.append(Vector3(-0.4, 0, -0.5) * tam)
		pts.append(Vector3(0.4, 0.2, 0.5) * tam)
	var mn := pts[0]
	var mx := pts[0]
	for q in pts:
		mn = mn.min(q)
		mx = mx.max(q)
	cx = (mn.x + mx.x) * 0.5
	cz = (mn.z + mx.z) * 0.5
	y0 = mn.y
	y1 = mx.y
	for q in pts:
		var d := Vector2(q.x - cx, q.z - cz)
		var b := int(fposmod(d.angle(), TAU) / TAU * N) % N
		radios[b] = maxf(radios[b], d.length())
	# cerrar huecos (máximo en ventana) y suavizar (promedios)
	var r2 := PackedFloat32Array()
	r2.resize(N)
	for i in N:
		var m2 := 0.0
		for d2 in range(-3, 4):
			m2 = maxf(m2, radios[(i + d2 + N) % N])
		r2[i] = m2
	for pasada in 3:
		var r3 := PackedFloat32Array()
		r3.resize(N)
		for i in N:
			var acc := 0.0
			for d3 in range(-3, 4):
				acc += r2[(i + d3 + N) % N]
			r3[i] = acc / 7.0
		r2 = r3
	var rmax := 0.0
	for i in N:
		rmax = maxf(rmax, r2[i])
	for i in N:
		r2[i] = maxf(r2[i], rmax * 0.3) + rmax * 0.1
	var cy := (y0 + y1) * 0.5
	var h := maxf((y1 - y0) * 0.5 + rmax * 0.06, rmax * 0.22)
	var M := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in M + 1:
		var phi := lerpf(-PI * 0.5, PI * 0.5, float(j) / M)
		for i in N + 1:
			var th := TAU * float(i % N) / N
			var rr := r2[i % N]
			var p := Vector3(cx + cos(th) * rr * cos(phi), cy + h * sin(phi), cz + sin(th) * rr * cos(phi))
			var nrm := Vector3(cos(th) * cos(phi) / rr, sin(phi) / h, sin(th) * cos(phi) / rr).normalized()
			st.set_normal(nrm)
			st.set_uv(Vector2(float(i) / N, float(j) / M))
			st.add_vertex(p)
	for j in M:
		for i in N:
			var a0 := j * (N + 1) + i
			var a1 := a0 + 1
			var b0 := a0 + N + 1
			var b1 := b0 + 1
			st.add_index(a0)
			st.add_index(a1)
			st.add_index(b0)
			st.add_index(a1)
			st.add_index(b1)
			st.add_index(b0)
	var malla := st.commit()
	_lentes[k] = malla
	return malla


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
			# abanico hacia arriba: ninguna espina propia baja, que abajo se confunde con fuego enemigo
			for k in 10:
				_bala(v["pos"], ARRIBA + deg_to_rad(lerpf(-100.0, 100.0, k / 9.0)) + randf_range(-0.05, 0.05), 520.0, Balas.ESPINA, Color(1.0, 0.4, 0.6, 0.75), 4.0, 2.2)
			juego.efectos.luz(v["pos"], 26.0, Color(1.0, 0.4, 0.55), 0.18, 0.8)
			_vainas.remove_at(i)
			continue
		if randf() < 0.5:
			juego.efectos.luz(v["pos"], 10.0, Color(1.0, 0.35, 0.5), 0.12, 0.7)
		i += 1


# ---------------------------------------------------------------- Brotes: rayos de savia

const SAVIA_ROJO := Color(1.0, 0.16, 0.12)
const ESPINA_SEMILLA := 0.95      # daño de una volea de Semilla = esto × (3 + 2·potencia), repartido
const ESPINA_TRONCO := 0.93


## Cada rango pega más fuerte (rayos y espinas de los Brotes)
func k_rango() -> float:
	return 1.0 + 0.12 * rango


## Bocas de los rayos de savia de la nave según ARMA, rango y foco:
## [{o (desde pos), ang, ancho (px de choque; se dibuja 2,2×), dps, pulso, pulso_v, fil}].
## Semilla: 2 a los lados (con foco se juntan en uno) · Gran Tronco: 3 desde el casco (con foco
## convergen en un punto). Rango 1: un par más · rango 3: más anchos y trenzados (raíces).
func savia_bocas() -> Array:
	var out: Array = []
	var P := float(potencia)
	var kr := k_rango()
	var kw := 1.3 if rango >= 3 else 1.0
	var fil := 4 if rango >= 3 else (2 if nave == "semilla" else 3)
	var k := _savia_junta
	if nave == "semilla":
		var d_abierto := (3.5 + 2.5 * (P - 1.0)) * kr
		var d_foco := (41.0 + 11.75 * (P - 1.0)) * kr
		# primero las bocas que no se juntan: al juntarse en foco solo sobra la última
		if rango >= 1:
			for lado in [-1.0, 1.0]:
				out.append({"o": Vector2(lado * lerpf(50.0, 18.0, k), 2.0), "ang": ARRIBA + lado * lerpf(0.13, 0.0, k),
					"ancho": 12.0 * kw, "dps": d_abierto * 0.6, "pulso": 0.12, "pulso_v": 11.0, "fil": 2})
		if k >= 0.999:
			out.append({"o": Vector2(0, -16), "ang": ARRIBA, "ancho": 26.0 * kw, "dps": d_foco * 2.0, "pulso": 0.1, "pulso_v": 9.0, "fil": fil + 1})
		else:
			for lado in [-1.0, 1.0]:
				out.append({"o": Vector2(lado * lerpf(30.0, 0.0, k), lerpf(-6.0, -16.0, k)), "ang": ARRIBA + lado * lerpf(0.05, 0.0, k),
					"ancho": lerpf(20.0, 26.0, k) * kw, "dps": lerpf(d_abierto, d_foco, k), "pulso": 0.1, "pulso_v": 9.0, "fil": fil})
	elif nave == "tronco":
		var fp := Vector2(0, -240)
		var pts := [Vector2(-26, -10), Vector2(0, -44), Vector2(26, -10)]
		if rango >= 1:
			pts.append(Vector2(-44, 6))
			pts.append(Vector2(44, 6))
		for i in pts.size():
			var pc: Vector2 = pts[i]
			var abierto := ARRIBA + signf(pc.x) * (0.1 if absf(pc.x) < 30.0 else 0.2)
			var centro := pc.x == 0.0
			var exterior := i >= 3
			var d := (5.5 + 1.0 * (P - 1.0)) if centro else (4.5 + 0.9 * (P - 1.0))
			if exterior:
				d *= 0.7
			out.append({"o": pc, "ang": lerp_angle(abierto, (fp - pc).angle(), k),
				"ancho": (16.0 if centro else (14.0 if not exterior else 10.0)) * kw, "dps": d * kr,
				"pulso": 0.2, "pulso_v": 5.0 + i * 0.7, "fil": fil})
	return out


func _paso_savia(dt: float) -> void:
	_savia_junta = move_toward(_savia_junta, 1.0 if foco else 0.0, dt * 7.0)
	var bocas := savia_bocas()
	while _savia.size() > bocas.size():
		var sobra: Dictionary = _savia.pop_back()
		sobra["vivo"] = false
	for i in bocas.size():
		var b: Dictionary = bocas[i]
		var o: Vector2 = pos + (b["o"] as Vector2)
		if i >= _savia.size() or not _savia[i]["vivo"]:
			var nuevo: Dictionary = juego.rayos.nuevo(o, b["ang"], 1000.0, b["ancho"], SAVIA_ROJO, 0.0, -1.0, false)
			nuevo["estilo"] = "savia"
			nuevo["dueno"] = idx
			if i >= _savia.size():
				_savia.append(nuevo)
			else:
				_savia[i] = nuevo
		var r: Dictionary = _savia[i]
		r["o"] = o
		r["ang"] = b["ang"]
		r["ancho"] = b["ancho"]
		r["dps"] = b["dps"]
		r["pulso"] = b["pulso"]
		r["pulso_v"] = b["pulso_v"]
		r["fil"] = b["fil"]
		r["rango"] = rango
	_paso_ramas()
	_paso_flor(dt)


## ¿Este rayo está pegando ahora? Devuelve el punto de contacto o Vector2.INF.
func _savia_pega(r: Dictionary) -> Vector2:
	if r.has("golpe_t") and juego.rayos.reloj - float(r["golpe_t"]) < 0.06:
		return (r["o"] as Vector2) + Vector2.from_angle(r["ang"]) * float(r["golpe_d"])
	return Vector2.INF


## Rango 2+: cada rayo que pega se ramifica hacia la unidad más cercana al punto de contacto.
func _paso_ramas() -> void:
	var quiere: Array = []
	if rango >= 2:
		for r in _savia:
			var hit := _savia_pega(r)
			if hit.x == INF:
				continue
			var mejor: Vector2 = Vector2.INF
			var bd := 300.0 * 300.0
			for e in juego.enemigos:
				if e.muerto or e.muriendo >= 0.0 or e.pos.y < -20.0 or (e.jefe and e.invul > 50.0):
					continue
				if Rayos.distancia(r, e.pos) < e.r + float(r["ancho"]):
					continue
				var d2: float = hit.distance_squared_to(e.pos)
				if d2 < bd:
					bd = d2
					mejor = e.pos
			if mejor.x != INF:
				quiere.append([hit, mejor, r])
	while _savia_ramas.size() > quiere.size():
		var sobra: Dictionary = _savia_ramas.pop_back()
		sobra["vivo"] = false
	for i in quiere.size():
		var hit: Vector2 = quiere[i][0]
		var dst: Vector2 = quiere[i][1]
		var padre: Dictionary = quiere[i][2]
		if i >= _savia_ramas.size() or not _savia_ramas[i]["vivo"]:
			var nuevo: Dictionary = juego.rayos.nuevo(hit, (dst - hit).angle(), hit.distance_to(dst), 6.0, SAVIA_ROJO, 0.0, -1.0, false)
			nuevo["estilo"] = "savia"
			nuevo["dueno"] = idx
			if i >= _savia_ramas.size():
				_savia_ramas.append(nuevo)
			else:
				_savia_ramas[i] = nuevo
		var rr: Dictionary = _savia_ramas[i]
		rr["o"] = hit
		rr["ang"] = (dst - hit).angle()
		rr["largo"] = hit.distance_to(dst) + 10.0
		rr["ancho"] = float(padre["ancho"]) * 0.6
		rr["dps"] = float(padre["dps"]) * 0.35
		rr["pulso"] = 0.25
		rr["pulso_v"] = 13.0
		rr["fil"] = 2
		rr["rango"] = rango


## Rango 4: cada pocos segundos el punto de contacto florece en un estallido de espinas.
func _paso_flor(dt: float) -> void:
	_savia_flor = maxf(0.0, _savia_flor - dt)
	if rango < 4 or _savia_flor > 0.0:
		return
	var hit := Vector2.INF
	for r in _savia:
		var h := _savia_pega(r)
		if h.x != INF and (hit.x == INF or h.y > hit.y):
			hit = h
	if hit.x == INF:
		return
	_savia_flor = 2.4 if nave == "semilla" else 2.8
	var n := 12 if nave == "semilla" else 16
	var desde := pos + (hit - pos) / ESC                   # _bala vuelve a escalar desde pos
	for k in n:
		var c := Color(1.0, 0.36, 0.55, 0.9) if k % 2 == 0 else Color(1.0, 0.2, 0.18, 0.9)
		var bi := _bala(desde, TAU * (k + 0.5) / n + randf_range(-0.06, 0.06), 430.0, Balas.ESPINA, c, 6.0, 3.0)
		if bi >= 0:
			juego.balas.jug.vida[bi] = 0.5     # se apaga cerca de la flor: no llega abajo como una bala enemiga
	if juego.dibujar:
		# flor de gas: pétalos rojos y rosados que se abren desde el punto de contacto (por debajo)
		juego.efectos.gas(hit, 90.0, Color(0.7, 0.06, 0.12), Color(1.0, 0.4, 0.55), 0.25, 0.6, Vector2(0, -20), -2.0, 2.4, 0.45)
		if juego.particulas != null:
			for k in 8:
				var dir := Vector2.from_angle(TAU * k / 8.0 + randf_range(-0.2, 0.2))
				juego.particulas.gas(hit + dir * 34.0, randf_range(36, 52), Color(1.0, 0.18 if k % 2 == 0 else 0.4, 0.32, 0.42),
					randf_range(0.45, 0.7), dir * randf_range(110, 170), -2.0, 1.6)
	Sfx.play("tiro_brotes")


func _quitar_savia() -> void:
	for r in _savia:
		r["vivo"] = false
	_savia.clear()
	for r in _savia_ramas:
		r["vivo"] = false
	_savia_ramas.clear()
	_savia_junta = 0.0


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
