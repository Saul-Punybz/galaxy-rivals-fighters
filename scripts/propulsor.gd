class_name Propulsor
extends RefCounted
## Llamas de motor en las toberas reales del modelo (Modelos.toberas): un cono abierto por tobera
## con shaders/vfx_llama.gdshader y una estela de gas (Particulas) que queda atrás en el mundo, así
## se curva sola cuando la nave se mueve de lado. Crece al acelerar y se acorta al frenar.

const ESTILO := {"imperio": 0.0, "marchitos": 1.0, "brotes": 2.0, "custodios": 3.0, "cristal": 3.0}
## [núcleo, funda, borde] por raza
const TONOS := {
	"imperio": [Color(1.0, 0.97, 0.85), Color(1.0, 0.7, 0.18), Color(0.95, 0.32, 0.04)],
	"marchitos": [Color(0.95, 0.86, 1.0), Color(0.62, 0.24, 1.0), Color(0.32, 0.06, 0.62)],
	"brotes": [Color(1.0, 0.86, 0.9), Color(1.0, 0.24, 0.3), Color(0.9, 0.1, 0.4)],
	"custodios": [Color(0.85, 1.0, 0.9), Color(0.15, 1.0, 0.55), Color(0.02, 0.5, 0.25)],
	"cristal": [Color(0.9, 0.97, 1.0), Color(0.4, 0.75, 1.0), Color(0.15, 0.3, 0.9)],
}

static var _mat: ShaderMaterial
static var _mallas := {}

var llamas: Array = []            # MeshInstance3D
var toberas: Array = []           # Vector3 en el espacio de la raíz del modelo
var raza := "imperio"
var largo := 1.0
var radio := 0.2
var empuje := 1.0
var _emitir := 0.0
var raiz: Node3D


static func _material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/vfx_llama.gdshader")
		_mat.render_priority = 0
	return _mat


static func _cono() -> CylinderMesh:
	if not _mallas.has("cono"):
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 0.12
		c.height = 1.0
		c.radial_segments = 12
		c.rings = 4
		c.cap_top = false
		c.cap_bottom = false
		_mallas["cono"] = c
	return _mallas["cono"]


## modelo = lo que devuelve Modelos.instancia(clave, tam). k_largo/k_radio en fracción de tam.
static func crear(modelo: Node3D, clave: String, tam: float, raza_: String, k_largo := 0.34, k_radio := 0.05, maximo := 4) -> Propulsor:
	var pr := Propulsor.new()
	pr.raiz = modelo
	pr.raza = raza_ if TONOS.has(raza_) else "cristal"
	pr.largo = tam * k_largo
	pr.radio = tam * k_radio
	var lista := Modelos.toberas(clave, maximo)
	var tonos: Array = TONOS[pr.raza]
	var i := 0
	for t in lista:
		var p: Vector3 = (t as Vector3) * tam
		pr.toberas.append(p)
		var mi := MeshInstance3D.new()
		mi.mesh = _cono()
		mi.material_override = _material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation_degrees = Vector3(90, 0, 0)
		mi.set_instance_shader_parameter("c_nucleo", tonos[0])
		mi.set_instance_shader_parameter("c_funda", tonos[1])
		mi.set_instance_shader_parameter("c_borde", tonos[2])
		mi.set_instance_shader_parameter("p", Vector4(1.0, 1.0, ESTILO[pr.raza], float(i) * 0.37 + randf()))
		modelo.add_child(mi)
		pr.llamas.append(mi)
		i += 1
	pr.actualizar(1.0, 0.0)
	return pr


## empuje: 0 frena · 1 crucero · 2 acelera. lateral: -1..1 (la llama se tuerce al lado contrario)
func actualizar(empuje_: float, lateral: float, intensidad := 1.0) -> void:
	empuje = lerpf(empuje, empuje_, 0.2)
	var l := largo * (0.55 + 0.45 * empuje)
	for k in llamas.size():
		var mi: MeshInstance3D = llamas[k]
		var p: Vector3 = toberas[k]
		mi.scale = Vector3(radio, l, radio)
		mi.position = p + Vector3(-lateral * l * 0.25, 0, l * 0.5)
		mi.rotation = Vector3(PI * 0.5, 0, lateral * 0.5)
		var q: Vector4 = mi.get_instance_shader_parameter("p")
		mi.set_instance_shader_parameter("p", Vector4(intensidad, empuje, q.z, q.w))


## Estela: suelta gas desde cada tobera (en el mundo) a `ritmo` bocanadas por segundo y tobera
func estela(part: Particulas, dt: float, ritmo := 26.0, k_tam := 1.0) -> void:
	if part == null or raiz == null or not raiz.is_inside_tree():
		return
	_emitir += dt * ritmo
	var tonos: Array = TONOS[raza]
	var xf := raiz.global_transform
	while _emitir >= 1.0:
		_emitir -= 1.0
		for p in toberas:
			var w: Vector3 = xf * ((p as Vector3) + Vector3(0, 0, largo * 0.7 * (0.5 + 0.5 * empuje)))
			var c: Color = (tonos[1] as Color).lerp(tonos[2], randf() * 0.6)
			part.gas3(w + Vector3(randf_range(-0.1, 0.1), 0, 0), radio * 2.6 * k_tam, Color(c, 0.55), randf_range(0.25, 0.4),
				xf.basis.z.normalized() * 3.0, 1.6)


func quitar() -> void:
	for mi in llamas:
		if is_instance_valid(mi):
			mi.queue_free()
	llamas.clear()
