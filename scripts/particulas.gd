class_name Particulas
extends Node3D
## Partículas estilizadas en un solo MultiMesh (shaders/vfx_puff.gdshader): gas con borde de
## erosión, chispas alargadas, cargas en la boca de las armas, ascuas de contacto y esporas.
## Arreglos empaquetados, sin un nodo por partícula. Las "marcas" (cargas, ascuas, bocas
## encendidas) son de un solo cuadro: se piden cada cuadro mientras duran.

const GAS := 0
const CHISPA := 1
const CARGA := 2
const ASCUA := 3
const ESPORA := 4
const CAP := 2400
const CAP_MARCAS := 400

var n := 0
var pos := PackedVector3Array()
var vel := PackedVector3Array()
var edad := PackedFloat32Array()
var vida := PackedFloat32Array()
var tam := PackedFloat32Array()
var crece := PackedFloat32Array()
var tipo := PackedInt32Array()
var sem := PackedFloat32Array()
var col := PackedColorArray()
var cantidad := 1.0
# marcas de un cuadro
var _m_pos := PackedVector3Array()
var _m_tam := PackedFloat32Array()
var _m_tipo := PackedInt32Array()
var _m_col := PackedColorArray()
var _m_k := PackedFloat32Array()
var _m_sem := PackedFloat32Array()
var _mm: MultiMesh
var _buf := PackedFloat32Array()


func _ready() -> void:
	pos.resize(CAP); vel.resize(CAP); edad.resize(CAP); vida.resize(CAP); tam.resize(CAP)
	crece.resize(CAP); tipo.resize(CAP); sem.resize(CAP); col.resize(CAP)
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(1, 1)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vfx_puff.gdshader")
	mat.render_priority = 2
	q.material = mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = q
	_mm.instance_count = CAP + CAP_MARCAS
	_mm.visible_instance_count = 0
	_buf.resize((CAP + CAP_MARCAS) * 20)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-300, -100, -300), Vector3(600, 200, 600))
	add_child(mi)


func _nueva(t: int, p3: Vector3, v3: Vector3, tam_m: float, c: Color, vida_s: float, crece_k := 0.0) -> void:
	if n >= CAP:
		return
	var i := n
	n += 1
	pos[i] = p3
	vel[i] = v3
	edad[i] = 0.0
	vida[i] = maxf(vida_s, 0.02)
	tam[i] = tam_m
	crece[i] = crece_k
	tipo[i] = t
	sem[i] = randf()
	col[i] = c


func _v3(v: Vector2) -> Vector3:
	return Vector3(v.x * GR.K, 0.0, v.y * GR.zs())


## Bocanada de gas aditivo con borde de erosión. tam en px lógicos.
func gas(p: Vector2, tam_px: float, c: Color, vida_s := 0.5, v := Vector2.ZERO, h := 0.6, crece_k := 1.2) -> void:
	if cantidad < 1.0 and randf() > cantidad:
		return
	_nueva(GAS, GR.a3d(p, h), _v3(v), tam_px * GR.K, c, vida_s, crece_k)


## Gas ya en coordenadas del mundo (estelas de motor que salen de toberas reales)
func gas3(p3: Vector3, tam_m: float, c: Color, vida_s: float, v3 := Vector3.ZERO, crece_k := 1.0) -> void:
	_nueva(GAS, p3, v3, tam_m, c, vida_s, crece_k)


func chispa(p: Vector2, v: Vector2, largo_px: float, c: Color, vida_s := 0.25, h := 0.8) -> void:
	_nueva(CHISPA, GR.a3d(p, h), _v3(v), largo_px * GR.K, c, vida_s)


func espora(p: Vector2, tam_px: float, c: Color, vida_s := 0.6, v := Vector2.ZERO) -> void:
	_nueva(ESPORA, GR.a3d(p, 0.8), _v3(v), tam_px * GR.K, c, vida_s, 0.3)


## Impacto: gas del color del arma + chispas que saltan hacia atrás
func impacto(p: Vector2, c: Color, fuerza := 1.0, dir := Vector2(0, 1)) -> void:
	gas(p, 26.0 * fuerza, c, 0.32, Vector2(randf_range(-30, 30), -20), 1.0, 1.4)
	for k in int(2 + 2 * fuerza):
		var a := dir.angle() + randf_range(-1.1, 1.1)
		chispa(p, Vector2.from_angle(a) * randf_range(220, 420), randf_range(10, 22) * fuerza, c, randf_range(0.12, 0.24))


## Marca de un cuadro: carga en una boca (k 0..1), ascua de contacto, boca encendida
func marca(p: Vector2, tam_px: float, c: Color, k := 1.0, t := CARGA, h := 1.2, semilla := -1.0) -> void:
	if _m_pos.size() >= CAP_MARCAS:
		return
	_m_pos.append(GR.a3d(p, h))
	_m_tam.append(tam_px * GR.K)
	_m_tipo.append(t)
	_m_col.append(c)
	_m_k.append(k)
	_m_sem.append(semilla)


func marca3(p3: Vector3, tam_m: float, c: Color, k := 1.0, t := CARGA) -> void:
	if _m_pos.size() >= CAP_MARCAS:
		return
	_m_pos.append(p3)
	_m_tam.append(tam_m)
	_m_tipo.append(t)
	_m_col.append(c)
	_m_k.append(k)
	_m_sem.append(-1.0)


func paso(dt: float) -> void:
	var i := 0
	while i < n:
		var e := edad[i] + dt
		if e >= vida[i]:
			n -= 1
			if i != n:
				pos[i] = pos[n]; vel[i] = vel[n]; edad[i] = edad[n]; vida[i] = vida[n]; tam[i] = tam[n]
				crece[i] = crece[n]; tipo[i] = tipo[n]; sem[i] = sem[n]; col[i] = col[n]
			continue
		edad[i] = e
		pos[i] += vel[i] * dt
		vel[i] *= maxf(0.0, 1.0 - 2.2 * dt)
		i += 1


func dibujar() -> void:
	var o := 0
	var total := 0
	for i in n:
		var k := edad[i] / vida[i]
		var s := tam[i] * (1.0 + crece[i] * k)
		var p3 := pos[i]
		if tipo[i] == CHISPA:
			# trazo alargado en su dirección, en el plano del campo
			var v := vel[i]
			var l := v.length()
			var d := Vector3(0, 0, 1) if l < 0.001 else v / l
			var ancho := s * 0.22
			var largo := s * (1.0 - k * 0.5)
			var x := Vector3(d.z, 0, -d.x) * ancho
			var z := d * largo
			_buf[o] = x.x; _buf[o + 1] = 0.0; _buf[o + 2] = z.x; _buf[o + 3] = p3.x
			_buf[o + 4] = 0.0; _buf[o + 5] = 1.0; _buf[o + 6] = 0.0; _buf[o + 7] = p3.y
			_buf[o + 8] = x.z; _buf[o + 9] = 0.0; _buf[o + 10] = z.z; _buf[o + 11] = p3.z
		else:
			_buf[o] = s; _buf[o + 1] = 0.0; _buf[o + 2] = 0.0; _buf[o + 3] = p3.x
			_buf[o + 4] = 0.0; _buf[o + 5] = s; _buf[o + 6] = 0.0; _buf[o + 7] = p3.y
			_buf[o + 8] = 0.0; _buf[o + 9] = 0.0; _buf[o + 10] = s; _buf[o + 11] = p3.z
		var c := col[i]
		_buf[o + 12] = c.r; _buf[o + 13] = c.g; _buf[o + 14] = c.b; _buf[o + 15] = c.a
		_buf[o + 16] = float(tipo[i]); _buf[o + 17] = k; _buf[o + 18] = sem[i]; _buf[o + 19] = 1.0
		o += 20
		total += 1
	for m in _m_pos.size():
		var s2 := _m_tam[m]
		var p4 := _m_pos[m]
		_buf[o] = s2; _buf[o + 1] = 0.0; _buf[o + 2] = 0.0; _buf[o + 3] = p4.x
		_buf[o + 4] = 0.0; _buf[o + 5] = s2; _buf[o + 6] = 0.0; _buf[o + 7] = p4.y
		_buf[o + 8] = 0.0; _buf[o + 9] = 0.0; _buf[o + 10] = s2; _buf[o + 11] = p4.z
		var c2 := _m_col[m]
		_buf[o + 12] = c2.r; _buf[o + 13] = c2.g; _buf[o + 14] = c2.b; _buf[o + 15] = c2.a
		_buf[o + 16] = float(_m_tipo[m]); _buf[o + 17] = 0.0; _buf[o + 18] = _m_sem[m] if _m_sem[m] >= 0.0 else float(m) * 0.137; _buf[o + 19] = _m_k[m]
		o += 20
		total += 1
	_mm.buffer = _buf
	_mm.visible_instance_count = total
	_m_pos.clear(); _m_tam.clear(); _m_tipo.clear(); _m_col.clear(); _m_k.clear(); _m_sem.clear()


func vaciar() -> void:
	n = 0
	_m_pos.clear(); _m_tam.clear(); _m_tipo.clear(); _m_col.clear(); _m_k.clear(); _m_sem.clear()


func cuantos() -> int:
	return n
