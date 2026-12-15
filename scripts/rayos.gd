class_name Rayos
extends Node3D
## Rayos (láseres) del juego, enemigos y del jugador. Cada rayo es un diccionario que su dueño
## puede mover en cada paso (origen y ángulo); aquí se cuentan los tiempos, se prueba el choque
## (segmento contra círculo) y se dibuja con cuadros reciclados.
##
## Campos: o (Vector2 origen) · ang (rad; 0 = derecha, PI/2 = abajo) · largo · ancho (px) ·
## aviso (s de línea de aviso antes de encender) · dur (s encendido; <0 = hasta que lo apaguen) ·
## color · dps (daño por segundo a enemigos; rayos del jugador) · enemigo (bool) ·
## dueno (índice de jugador) · amarre (bool: no daña, frena al jugador) · t (edad) · vivo

var lista: Array = []
var _nodos: Array = []
var _mat: ShaderMaterial
var _quad: QuadMesh
var part: Particulas                  # bocas encendidas y quemaduras en el punto de contacto
var reloj := 0.0
var _mat_savia: ShaderMaterial         # estilo "savia" (Brotes): material propio, por debajo de las naves


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/rayo.gdshader")
	_mat.render_priority = 2
	_quad = QuadMesh.new()
	_quad.orientation = PlaneMesh.FACE_Y
	_quad.size = Vector2(1, 1)
	_quad.center_offset = Vector3(0, 0, 0.5)
	_quad.material = _mat
	_mat_savia = ShaderMaterial.new()
	_mat_savia.shader = load("res://shaders/rayo_savia.gdshader")
	_mat_savia.render_priority = 0


func nuevo(o: Vector2, ang: float, largo: float, ancho: float, color: Color, aviso := 0.0, dur := 1.0, enemigo := true) -> Dictionary:
	var r := {"o": o, "ang": ang, "largo": largo, "ancho": ancho, "color": color, "aviso": aviso, "dur": dur,
		"enemigo": enemigo, "dps": 0.0, "dueno": -1, "amarre": false, "t": 0.0, "vivo": true, "cancela": false}
	lista.append(r)
	return r


## ¿Hay un rayo enemigo apuntado (no de amarre) vivo o avisando?
func hay_enemigo_apuntado() -> bool:
	for r in lista:
		if r["vivo"] and r["enemigo"] and not r["amarre"] and float(r["largo"]) < GR.ALTO * 1.5 and absf(float(r["ang"]) - PI * 0.5) > 0.01:
			return true
	return false


func activo(r: Dictionary) -> bool:
	return r["vivo"] and float(r["t"]) >= float(r["aviso"])


func paso(dt: float) -> void:
	reloj += dt
	var i := 0
	while i < lista.size():
		var r: Dictionary = lista[i]
		r["t"] = float(r["t"]) + dt
		var d: float = r["dur"]
		if not r["vivo"] or (d >= 0.0 and float(r["t"]) > float(r["aviso"]) + d):
			r["vivo"] = false
			lista.remove_at(i)
			continue
		if r.has("giro") and activo(r):
			r["ang"] = float(r["ang"]) + float(r["giro"]) * dt
		i += 1


func vaciar(solo_enemigos := false) -> void:
	if solo_enemigos:
		for r in lista:
			if r["enemigo"]:
				r["vivo"] = false
		lista = lista.filter(func(r) -> bool: return r["vivo"])
	else:
		for r in lista:
			r["vivo"] = false
		lista.clear()


## Distancia de un punto al segmento del rayo
static func distancia(r: Dictionary, p: Vector2) -> float:
	var a: Vector2 = r["o"]
	var b: Vector2 = a + Vector2.from_angle(r["ang"]) * float(r["largo"])
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func dibujar() -> void:
	var k := GR.K
	var zs := GR.zs()
	while _nodos.size() < lista.size():
		var mi := MeshInstance3D.new()
		mi.mesh = _quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1000.0
		add_child(mi)
		_nodos.append(mi)
	for j in _nodos.size():
		var mi: MeshInstance3D = _nodos[j]
		if j >= lista.size():
			mi.visible = false
			continue
		var r: Dictionary = lista[j]
		mi.visible = true
		var on := activo(r)
		var ang: float = r["ang"]
		var f := Vector2.from_angle(ang)
		var largo: float = r["largo"]
		var ancho: float = float(r["ancho"]) * (2.2 if on else 0.9)
		if not on:
			ancho = maxf(6.0, float(r["ancho"]) * 0.6)
		# al encender crece y al final se adelgaza
		var vida := 1.0
		var d: float = r["dur"]
		if on and d > 0.0:
			var tt := float(r["t"]) - float(r["aviso"])
			vida = minf(1.0, tt / 0.08) * minf(1.0, (d - tt) / 0.15 + 0.2)
			ancho *= clampf(vida, 0.3, 1.0)
		var a2: Vector2 = r["o"]
		largo = GR.recortar(a2, f, largo)
		# rayo del jugador que pega: se corta en el blanco y deja una quemadura
		var pega: bool = on and r.has("golpe_t") and reloj - float(r["golpe_t"]) < 0.06 and not r.get("cancela", false)
		if pega:
			largo = minf(largo, float(r["golpe_d"]))
		var solar := String(r.get("estilo", "")) == "solar"
		var savia := String(r.get("estilo", "")) == "savia"
		mi.material_override = _mat_savia if savia else null
		if savia:
			_dibujar_savia(mi, r, a2, f, GR.recortar(a2, f, float(r["largo"])), pega)
			continue
		var marchito := String(r.get("estilo", "")) == "marchito"
		if part != null:
			var c0: Color = r["color"]
			var w0: float = float(r["ancho"])
			if on and marchito and r.get("tramo", false):
				pass
			elif on and marchito:
				# sin fogonazo en la boca (no tapa la nave); en el blanco, una mancha de corrosión que crece con la carga
				if pega:
					var kc := float(r.get("carga", 0.0))
					part.marca(a2 + f * largo, w0 * (1.6 + 1.6 * kc) + 12.0, Color(c0.darkened(0.2), 0.35 + 0.25 * kc), 1.0, Particulas.ASCUA)
			elif on and solar:
				if pega:
					part.marca(a2 + f * largo, minf(w0 * 1.4 + 10.0, 40.0), c0, 0.5, Particulas.ASCUA)
					if randf() < 0.25:
						part.chispa(a2 + f * largo, Vector2(randf_range(-160, 160), randf_range(40, 160)), 10.0, Color(1.0, 0.55, 0.2), 0.3)
			elif on:
				part.marca(a2, w0 * 3.2 + 14.0, c0, 1.0)
				if pega:
					part.marca(a2 + f * largo, w0 * 3.0 + 22.0, c0, 1.0, Particulas.ASCUA)
			elif r["enemigo"]:
				var k0 := clampf(float(r["t"]) / maxf(float(r["aviso"]), 0.01), 0.0, 1.0)
				part.marca(a2, (w0 * 3.0 + 16.0) * (0.4 + 0.6 * k0), c0, k0)
		var o := GR.a3d(a2, 0.0)
		var fin := GR.a3d(a2 + f * largo, 0.0)
		var bz := fin - o
		var bx := Vector3(-f.y * k, 0, f.x * zs) * ancho
		mi.transform = Transform3D(Basis(bx, Vector3.UP, bz), o)
		var c: Color = r["color"]
		mi.set_instance_shader_parameter("color", c)
		if not r.has("sem"):
			r["sem"] = randf()
		# marchito: 3 + carga · tramo de una trenza (sin puntas, el ruido sigue de un tramo a otro): 5 + carga
		var modo := ((5.0 if r.get("tramo", false) else 3.0) + clampf(float(r.get("carga", 0.0)), 0.0, 0.99)) if marchito else ((2.2 if r.get("tramo", false) else 2.0) if solar else 1.0)
		if r.get("oculto", false):
			mi.visible = false                # rayo de daño escondido dentro de otro dibujo (la quemadura sí queda)
		mi.set_instance_shader_parameter("estado", Vector4(modo if on else 0.0, clampf(vida, 0.0, 1.0) * (1.0 if r["enemigo"] else 0.75), largo, r["sem"]))


## Rayo de savia (Brotes): sostenido, pulsa de grosor, no se corta en el blanco (atraviesa) y deja
## gas rojo donde pega. r["pulso"] = amplitud del pulso de grosor · r["rango"] · r["fil"] = filamentos.
const SAVIA_H := -4.0


func _dibujar_savia(mi: MeshInstance3D, r: Dictionary, a2: Vector2, f: Vector2, largo: float, pega: bool) -> void:
	var on := activo(r)
	if not r.has("sem"):
		r["sem"] = randf()
	var sem: float = r["sem"]
	var edad := float(r["t"]) - float(r["aviso"])
	var crece := clampf(edad / 0.12, 0.15, 1.0)
	var pulso := 1.0 + float(r.get("pulso", 0.1)) * sin(reloj * float(r.get("pulso_v", 8.0)) + sem * TAU)
	var ancho := float(r["ancho"]) * 2.2 * crece * pulso
	var vida := 1.0
	var d: float = r["dur"]
	if d > 0.0:
		vida = clampf((d - edad) / 0.12, 0.0, 1.0)
		ancho *= maxf(vida, 0.3)
	var c: Color = r["color"]
	if part != null and on and pega:
		# gas rojo donde pega (atraviesa: el rayo sigue hasta el borde)
		var pc := a2 + f * float(r["golpe_d"])
		if randf() < 0.22:
			part.gas(pc + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)) * ancho, minf(ancho * randf_range(0.5, 0.8), 34.0),
				Color(0.75, randf_range(0.06, 0.16), randf_range(0.08, 0.16), 0.4), randf_range(0.3, 0.5),
				Vector2(randf_range(-40, 40), randf_range(-70, -20)), -2.0, 1.6)
		if randf() < 0.5:
			part.marca(pc, minf(ancho * 0.35 + 6.0, 22.0), Color(0.85, 0.12, 0.16), 0.3, Particulas.ASCUA, -2.0)
	var k := GR.K
	var zs := GR.zs()
	# un poco por debajo del plano del juego: las naves y el jefe lo tapan (la profundidad decide)
	var o := GR.a3d(a2, SAVIA_H)
	var fin := GR.a3d(a2 + f * largo, SAVIA_H)
	var bx := Vector3(-f.y * k, 0, f.x * zs) * ancho
	mi.transform = Transform3D(Basis(bx, Vector3.UP, fin - o), o)
	mi.set_instance_shader_parameter("color", c)
	mi.set_instance_shader_parameter("estado", Vector4(1.0 if on else 0.0, vida * float(r.get("k_vis", 1.0)), largo, sem))
	mi.set_instance_shader_parameter("savia", Vector4(float(r.get("rango", 0)), float(r.get("fil", 2)), 0.0, 0.0))
