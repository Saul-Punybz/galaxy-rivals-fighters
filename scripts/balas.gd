class_name Balas
extends Node3D
## Sistema central de balas: sin un nodo por bala. Tres conjuntos con arreglos empaquetados
## (enemigas, del jugador y fichas de puntos) y un MultiMesh por conjunto, que se rellena de un
## golpe (set buffer) en cada cuadro.
##
## Comportamientos (comp):
##   NORMAL   · velocidad con aceleración (acc, px/s²) y giro (rad/s)
##   SENO     · avanza por una línea base y oscila a los lados (a1 amplitud, a2 frecuencia, a3 fase)
##   RACIMO   · al cumplir a1 segundos revienta en un anillo de a2 balas a a3 px/s
##   GRAVEDAD · acelera hacia el punto (a1, a2) con fuerza a3 (balas que se curvan al centro)
##   BUSCA    · (jugador) gira hacia el enemigo más cercano con fuerza a1. El HUESO además acelera
##              (sale lento y con peso) y, sin blanco, endereza hacia arriba.
##   RETARDO  · quieta/lenta a1 segundos y luego sale apuntada al jugador a a2 px/s

const ORBE := 0
const GRANO := 1
const ROMBO := 2
const ESPINA := 3
const GLOBO := 4
const LANZA := 5
const HUESO := 6          # Marchitos: misil orgánico de hueso con estela de gas
const VERTEBRA := 7       # Marchitos: vértebra del cuerpo de una serpiente del Carroñero

const NORMAL := 0
const SENO := 1
const RACIMO := 2
const GRAVEDAD := 3
const BUSCA := 4
const RETARDO := 5

const TAM := {ORBE: Vector2(1.0, 1.0), GRANO: Vector2(0.75, 1.7), ROMBO: Vector2(1.0, 1.35), ESPINA: Vector2(0.6, 2.2),
	GLOBO: Vector2(1.0, 1.0), LANZA: Vector2(0.55, 3.2), HUESO: Vector2(0.62, 2.1), VERTEBRA: Vector2(0.62, 1.0)}

const MAX_ENEMIGAS := 2600
const MAX_JUGADOR := 900
const MAX_FICHAS := 900


class Pool:
	var vis_k := 1.0                 # escala visual (las enemigas se ven más grandes que su choque)
	var cap := 0
	var n := 0
	var pos := PackedVector2Array()
	var vel := PackedVector2Array()
	var base := PackedVector2Array()
	var acc := PackedFloat32Array()
	var giro := PackedFloat32Array()
	var rad := PackedFloat32Array()
	var edad := PackedFloat32Array()
	var vida := PackedFloat32Array()
	var a1 := PackedFloat32Array()
	var a2 := PackedFloat32Array()
	var a3 := PackedFloat32Array()
	var dmg := PackedFloat32Array()
	var forma := PackedInt32Array()
	var comp := PackedInt32Array()
	var flag := PackedInt32Array()       # enemigas: 1 = ya rozada · jugador: perforaciones que le quedan
	var due := PackedInt32Array()        # jugador: índice del jugador dueño · enemigas: color secundario
	var col := PackedColorArray()
	var ex := PackedFloat32Array()       # jugador: nivel de ARMA (dibujo) · enemigas: raza (dibujo)
	var est := PackedInt32Array()        # jugador: > 0 = revienta al impactar (queda en `estallidos`)
	var largo_k := 1.0                   # dibujo: largo extra (estela) y ancho extra
	var ancho_k := 1.0

	func _init(c: int) -> void:
		cap = c
		for a in [pos, vel, base]:
			(a as PackedVector2Array).resize(c)
		pos.resize(c); vel.resize(c); base.resize(c)
		acc.resize(c); giro.resize(c); rad.resize(c); edad.resize(c); vida.resize(c)
		a1.resize(c); a2.resize(c); a3.resize(c); dmg.resize(c)
		forma.resize(c); comp.resize(c); flag.resize(c); due.resize(c)
		col.resize(c)
		ex.resize(c)
		est.resize(c)

	func nueva() -> int:
		if n >= cap:
			return -1
		var i := n
		n += 1
		acc[i] = 0.0; giro[i] = 0.0; edad[i] = 0.0; vida[i] = 12.0
		a1[i] = 0.0; a2[i] = 0.0; a3[i] = 0.0; dmg[i] = 1.0
		comp[i] = 0; flag[i] = 0; due[i] = 0; forma[i] = 0; ex[i] = 0.0; est[i] = 0
		return i

	func quitar(i: int) -> void:
		n -= 1
		if i == n:
			return
		pos[i] = pos[n]; vel[i] = vel[n]; base[i] = base[n]
		acc[i] = acc[n]; giro[i] = giro[n]; rad[i] = rad[n]; edad[i] = edad[n]; vida[i] = vida[n]
		a1[i] = a1[n]; a2[i] = a2[n]; a3[i] = a3[n]; dmg[i] = dmg[n]
		forma[i] = forma[n]; comp[i] = comp[n]; flag[i] = flag[n]; due[i] = due[n]
		col[i] = col[n]
		ex[i] = ex[n]
		est[i] = est[n]

	func vaciar() -> void:
		n = 0


var ene := Pool.new(MAX_ENEMIGAS)
var jug := Pool.new(MAX_JUGADOR)
var fic := Pool.new(MAX_FICHAS)
var juego                              # Juego (sin tipo para evitar ciclos)
var max_simultaneas := 0
var tope_enemigas := MAX_ENEMIGAS       # se baja en calidad BAJA
var vel_mult := 1.0                     # dificultad: velocidad de las balas enemigas
var raza_actual := 0.0                  # quién dispara ahora (Patrones): 0 Imperio 1 Marchitos 2 Brotes 3 Custodios 4 Cristal
var forma_forzada := -1                # Patrones: forma propia de la raza para este disparo
var radio_k := 1.0
var nivel_actual := 0.0                 # nivel de ARMA de quien dispara (dibujo de las balas del jugador)
const RAZA_IDX := {"imperio": 0.0, "marchitos": 1.0, "brotes": 2.0, "custodios": 3.0, "cristal": 4.0}

var _mm_ene: MultiMesh
var _mm_jug: MultiMesh
var _mm_fic: MultiMesh
var _buf_ene := PackedFloat32Array()
var _buf_jug := PackedFloat32Array()
var _buf_fic := PackedFloat32Array()
## impactos de balas que revientan: [posición, dueño, tipo de estallido]; el dueño los recoge en su
## paso siguiente (se vacían al empezar cada paso de las balas del jugador)
var estallidos: Array = []
var _cola_racimo: Array = []           # racimos que reventaron este paso: [pos, n, vel, forma, color, comp]
var dibujar := true


func _ready() -> void:
	ene.vis_k = 1.5
	ene.largo_k = 1.6
	jug.largo_k = 2.8
	jug.ancho_k = 2.1
	_mm_jug = _crear_mm("res://shaders/bala_jugador.gdshader", MAX_JUGADOR, 1)
	_mm_ene = _crear_mm("res://shaders/bala_enemiga.gdshader", MAX_ENEMIGAS, 3)
	_mm_fic = _crear_mm("res://shaders/bala_jugador.gdshader", MAX_FICHAS, 2)
	_buf_ene.resize(MAX_ENEMIGAS * 20)
	_buf_jug.resize(MAX_JUGADOR * 20)
	_buf_fic.resize(MAX_FICHAS * 20)


func _crear_mm(shader: String, cap: int, prioridad: int) -> MultiMesh:
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(1, 1)
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	mat.render_priority = prioridad
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	add_child(mi)
	return mm


# ---------------------------------------------------------------- crear

## Bala enemiga. Devuelve el índice (o -1 si no cupo).
func enemiga(p: Vector2, v: Vector2, forma_: int, color: Color, radio := 5.0) -> int:
	if ene.n >= tope_enemigas:
		return -1
	var i := ene.nueva()
	if i < 0:
		return -1
	ene.pos[i] = p
	ene.base[i] = p
	ene.vel[i] = v * vel_mult
	ene.forma[i] = forma_ if forma_forzada < 0 else forma_forzada
	ene.col[i] = color
	ene.rad[i] = radio * radio_k
	ene.ex[i] = raza_actual
	return i


func del_jugador(p: Vector2, v: Vector2, forma_: int, color: Color, radio: float, dano: float, dueno: int, perfora := 1) -> int:
	var i := jug.nueva()
	if i < 0:
		return -1
	jug.pos[i] = p
	jug.base[i] = p
	jug.vel[i] = v
	jug.forma[i] = forma_
	jug.col[i] = color
	jug.rad[i] = radio
	jug.dmg[i] = dano
	jug.due[i] = dueno
	jug.flag[i] = perfora
	jug.vida[i] = 2.5
	jug.ex[i] = nivel_actual
	jug.giro[i] = randf()                 # semilla del dibujo (el jugador no usa giro)
	return i


func ficha(p: Vector2) -> void:
	var i := fic.nueva()
	if i < 0:
		return
	fic.pos[i] = p
	fic.vel[i] = Vector2(randf_range(-60, 60), randf_range(-90, -20))
	fic.col[i] = Color(1.0, 0.9, 0.55, 0.9)
	fic.rad[i] = 4.0
	fic.forma[i] = ROMBO


# ---------------------------------------------------------------- cancelar

## Borra las balas enemigas dentro del círculo (o todas con radio < 0) y deja fichas de puntos.
func cancelar(centro := Vector2.ZERO, radio := -1.0, con_fichas := true) -> int:
	var cuenta := 0
	var r2 := radio * radio
	var i := 0
	while i < ene.n:
		if radio < 0.0 or ene.pos[i].distance_squared_to(centro) < r2:
			if con_fichas and (cuenta % 2 == 0):
				ficha(ene.pos[i])
			ene.quitar(i)
			cuenta += 1
		else:
			i += 1
	return cuenta


## Borra las balas enemigas dentro de un rectángulo orientado (rayos grandes de furia)
func cancelar_rect(r: Rect2) -> int:
	var cuenta := 0
	var i := 0
	while i < ene.n:
		if r.has_point(ene.pos[i]):
			if cuenta % 2 == 0:
				ficha(ene.pos[i])
			ene.quitar(i)
			cuenta += 1
		else:
			i += 1
	return cuenta


# ---------------------------------------------------------------- paso

## Mueve las balas enemigas y prueba choque y roce contra los jugadores.
## jp: posiciones · jr: radios de golpe · jact: 1 si se le puede pegar. Devuelve [golpes, roces]
## como arreglos de índices de jugador.
func paso_enemigas(dt: float, jp: PackedVector2Array, jr: PackedFloat32Array, jact: PackedInt32Array, roce_r: float) -> Array:
	var golpes: Array = []
	var roces: Array = []
	var nj := jp.size()
	var p := ene
	var i := 0
	_cola_racimo.clear()
	while i < p.n:
		var e := p.edad[i] + dt
		p.edad[i] = e
		var v := p.vel[i]
		var c := p.comp[i]
		var a := p.acc[i]
		if a != 0.0:
			var s := v.length()
			var ns := clampf(s + a * dt, 25.0, 700.0)
			if s > 0.001:
				v *= ns / s
		var g := p.giro[i]
		if g != 0.0:
			v = v.rotated(g * dt)
		var q: Vector2
		if c == SENO:
			var b := p.base[i] + v * dt
			p.base[i] = b
			var dir := v.normalized()
			q = b + Vector2(-dir.y, dir.x) * sin(e * p.a2[i] + p.a3[i]) * p.a1[i]
		elif c == GRAVEDAD:
			var to := Vector2(p.a1[i], p.a2[i]) - p.pos[i]
			var d2 := maxf(to.length_squared(), 900.0)
			v += to / sqrt(d2) * p.a3[i] * dt
			q = p.pos[i] + v * dt
			if d2 < 400.0 and e > 0.5:
				p.quitar(i)
				continue
		elif c == RETARDO:
			if e < p.a1[i]:
				v *= 0.94
			elif p.flag[i] < 2 and nj > 0:
				var obj := jp[_mas_cercano(p.pos[i], jp, jact)]
				v = (obj - p.pos[i]).normalized() * p.a2[i]
				p.flag[i] = 2 + p.flag[i]
			q = p.pos[i] + v * dt
		elif c == RACIMO and e >= p.a1[i]:
			_cola_racimo.append([p.pos[i], int(p.a2[i]), p.a3[i], p.forma[i], p.col[i]])
			p.quitar(i)
			continue
		else:
			q = p.pos[i] + v * dt
		p.vel[i] = v
		p.pos[i] = q
		if e > p.vida[i] or q.x < -60.0 or q.x > GR.ANCHO + 60.0 or q.y < -80.0 or q.y > GR.ALTO + 60.0:
			if c != GRAVEDAD or e > p.vida[i]:
				p.quitar(i)
				continue
		var r := p.rad[i]
		var quitada := false
		for j in nj:
			if jact[j] == 0:
				continue
			var dx := q.x - jp[j].x
			if dx > roce_r + r or dx < -roce_r - r:
				continue
			var dy := q.y - jp[j].y
			var d2 := dx * dx + dy * dy
			var rr := r * 0.8 + jr[j]          # la bala es un poco más chica de lo que se ve
			if d2 < rr * rr:
				golpes.append([j, r])
				p.quitar(i)
				quitada = true
				break
			var rg := r + roce_r
			if (p.flag[i] & 1) == 0 and d2 < rg * rg:
				p.flag[i] = p.flag[i] | 1
				roces.append(j)
		if not quitada:
			i += 1
	for rc in _cola_racimo:
		var n: int = rc[1]
		var off := randf() * TAU
		for k in n:
			var ang := off + TAU * k / n
			enemiga(rc[0], Vector2.from_angle(ang) * float(rc[2]) / vel_mult, rc[3], rc[4], 5.0)
	max_simultaneas = maxi(max_simultaneas, p.n + jug.n)
	return [golpes, roces]


func _mas_cercano(p: Vector2, jp: PackedVector2Array, jact: PackedInt32Array) -> int:
	var best := 0
	var bd := INF
	for j in jp.size():
		if jact[j] == 0 and jp.size() > 1:
			continue
		var d := p.distance_squared_to(jp[j])
		if d < bd:
			bd = d
			best = j
	return best


## Mueve las balas del jugador. `buscar` = Callable(pos) -> Vector2 (posición del enemigo más cercano
## o Vector2.INF). `pegar` = Callable(pos, radio, daño, dueño, corrosión) -> bool (true si pegó).
func paso_jugador(dt: float, buscar: Callable, pegar: Callable) -> void:
	var p := jug
	estallidos.clear()
	var i := 0
	while i < p.n:
		var e := p.edad[i] + dt
		p.edad[i] = e
		var v := p.vel[i]
		var c := p.comp[i]
		var q: Vector2
		if c == BUSCA and e > 0.08:
			var obj: Vector2 = buscar.call(p.pos[i])
			var hueso := p.forma[i] == HUESO
			var s := v.length()
			if hueso:
				s = minf(s + 1100.0 * dt, 820.0)        # sale con peso y gana velocidad
			if obj.x != INF and (not hueso or obj.y < p.pos[i].y + 40.0):
				var want := (obj - p.pos[i]).normalized() * s
				v = v.lerp(want, clampf(p.a1[i] * dt, 0.0, 1.0)).normalized() * s
			elif hueso:
				v = v.lerp(Vector2(0.0, -s), clampf(2.0 * dt, 0.0, 1.0)).normalized() * s
			else:
				v = v.normalized() * s
			p.vel[i] = v
			var b := p.base[i] + v * dt
			p.base[i] = b
			var dir := v.normalized()
			q = b + Vector2(-dir.y, dir.x) * sin(e * 14.0 + p.a3[i]) * p.a2[i] * minf(1.0, e * 4.0)
		elif c == SENO:
			var b2 := p.base[i] + v * dt
			p.base[i] = b2
			var dir2 := v.normalized()
			q = b2 + Vector2(-dir2.y, dir2.x) * sin(e * 14.0 + p.a3[i]) * p.a2[i]
		else:
			q = p.pos[i] + v * dt
		p.pos[i] = q
		if e > p.vida[i] or q.x < -40.0 or q.x > GR.ANCHO + 40.0 or q.y < -50.0 or q.y > GR.ALTO + 40.0:
			p.quitar(i)
			continue
		if pegar.call(q, p.rad[i], p.dmg[i], p.due[i], p.acc[i], p.col[i]):
			if p.est[i] > 0:
				estallidos.append([q, p.due[i], p.est[i]])
			p.flag[i] -= 1
			if p.flag[i] <= 0:
				p.quitar(i)
				continue
		i += 1


## Fichas de puntos: flotan un instante y vuelan al jugador más cercano. Devuelve [índices de
## jugador que recogieron una ficha].
func paso_fichas(dt: float, jp: PackedVector2Array, jact: PackedInt32Array) -> Array:
	var tomadas: Array = []
	var p := fic
	var i := 0
	var nj := jp.size()
	while i < p.n:
		var e := p.edad[i] + dt
		p.edad[i] = e
		var v := p.vel[i]
		var q := p.pos[i]
		var j := -1
		if nj > 0:
			j = _mas_cercano(q, jp, jact)
		if e > 0.35 and j >= 0:
			var to := jp[j] - q
			var d := to.length()
			if d < 16.0:
				tomadas.append(j)
				p.quitar(i)
				continue
			v = v.lerp(to / maxf(d, 1.0) * (520.0 + e * 300.0), clampf(dt * 6.0, 0.0, 1.0))
		else:
			v *= 0.92
		p.vel[i] = v
		p.pos[i] = q + v * dt
		if e > 4.0:
			p.quitar(i)
			continue
		i += 1
	return tomadas


# ---------------------------------------------------------------- dibujo

func dibujar_todo() -> void:
	if not dibujar:
		return
	_llenar(ene, _mm_ene, _buf_ene, 1.0)
	_llenar(jug, _mm_jug, _buf_jug, 1.0)
	_llenar(fic, _mm_fic, _buf_fic, 1.0)


func _llenar(p: Pool, mm: MultiMesh, buf: PackedFloat32Array, _k: float) -> void:
	var k := GR.K
	var zs := GR.zs()
	var cx := GR.ANCHO * 0.5
	var cy := GR.ALTO * 0.5
	# proyección exacta al plano h=0 de la cámara en perspectiva (ver GR.a3d)
	GR.a3d(Vector2.ZERO)
	var th := GR._th
	var sp := GR._sp
	var cp := GR._cp
	var ccy := GR.cam_pos.y
	var ccz := GR.cam_pos.z
	var n := p.n
	var t := Time.get_ticks_msec() * 0.001
	for i in n:
		var q := p.pos[i]
		var f := p.forma[i]
		var r := p.rad[i] * 2.0 * p.vis_k
		var tam: Vector2 = TAM[f]
		var w := r * tam.x * p.ancho_k
		var l := r * tam.y * p.largo_k
		var fx := 0.0
		var fy := 1.0
		if p.largo_k > 1.0 or (f != ORBE and f != GLOBO):
			var v := p.vel[i]
			if p == jug and p.comp[i] == SENO:
				# la que serpentea mira hacia donde se mueve de verdad (avance + vaivén)
				var dv := v.normalized()
				v += Vector2(-dv.y, dv.x) * cos(p.edad[i] * 14.0 + p.a3[i]) * p.a2[i] * 14.0
			var s := v.length()
			if s > 0.001:
				fx = v.x / s
				fy = v.y / s
		elif f == ORBE:
			# los orbes giran despacio (se nota en el brillo del borde)
			fx = sin(t * 2.0 + i)
			fy = cos(t * 2.0 + i)
		var o := i * 20
		# columnas de la base: X local = derecha (perpendicular), Z local = avance
		buf[o] = -fy * k * w
		buf[o + 1] = 0.0
		buf[o + 2] = fx * k * l
		if p.largo_k > 1.0:
			# la cabeza va en la posición de la bala; la estela queda detrás
			q -= Vector2(fx, fy) * l * (0.5 - 0.5 / p.largo_k)
		var uu := (q.x - cx) / cy * th
		var vv := -(q.y - cy) / cy * th
		var dyy := minf(-sp + cp * vv, -0.02)
		var tt := -ccy / dyy
		buf[o + 3] = uu * tt
		buf[o + 4] = 0.0
		buf[o + 5] = 1.0
		buf[o + 6] = 0.0
		buf[o + 7] = 0.0
		buf[o + 8] = fx * zs * w
		buf[o + 9] = 0.0
		buf[o + 10] = fy * zs * l
		buf[o + 11] = ccz + (-cp - sp * vv) * tt
		var c := p.col[i]
		buf[o + 12] = c.r
		buf[o + 13] = c.g
		buf[o + 14] = c.b
		buf[o + 15] = c.a
		buf[o + 16] = float(f)
		buf[o + 17] = p.edad[i]
		buf[o + 18] = p.ex[i]
		buf[o + 19] = p.giro[i] if p.largo_k > 1.0 else 0.0
	mm.buffer = buf
	mm.visible_instance_count = n


func vaciar() -> void:
	ene.vaciar()
	jug.vaciar()
	fic.vaciar()
