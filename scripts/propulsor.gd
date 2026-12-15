class_name Propulsor
extends RefCounted
## Llamas de motor: una por tobera real del modelo (Modelos.toberas, medidas a mano). Cada llama
## nace en la boca de su tobera, con su mismo ancho, y va recta hacia atrás por el eje de la nave
## (todas paralelas): una sola forma continua, caliente en la boca, que se afina y se desvanece.
## Encima, una funda más larga y muy tenue hace de estela continua. Solo el largo cambia con el
## empuje; al moverse de lado la inclina el alabeo de la nave (las llamas cuelgan del modelo).
## Las naves sin motor (lista vacía) no llevan llama.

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
static var _malla: ArrayMesh

var llamas: Array = []            # [MeshInstance3D llama, MeshInstance3D funda]
var toberas: Array = []           # Vector4 (x, y, z, radio) ya escalado a la raíz del modelo
var raza := "imperio"
var largo := 1.0
var empuje := 1.0
var raiz: Node3D


static func _material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/vfx_llama.gdshader")
	return _mat


## Llama a lo largo de +Z: boca en z = 0 (radio 1), punta en z = 1 (radio ~0).
## UV.x da la vuelta, UV.y = 0 en la boca y 1 en la punta.
static func _llama() -> ArrayMesh:
	if _malla != null:
		return _malla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 14
	var anillos := 12
	for j in anillos:
		for i in seg:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var u := float(q[0]) / seg
				var v := float(q[1]) / anillos
				# perfil: casi recto en la boca, se afina hacia la punta
				var r := pow(1.0 - v, 0.75) * (1.0 + 0.12 * sin(v * PI))
				var ang := u * TAU
				var n := Vector3(cos(ang), sin(ang), 0.35).normalized()
				st.set_normal(n)
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(cos(ang) * r, sin(ang) * r, v))
	_malla = st.commit()
	return _malla


## modelo = lo que devuelve Modelos.instancia(clave, tam). k_largo en fracción de tam.
static func crear(modelo: Node3D, clave: String, tam: float, raza_: String, k_largo := 0.34, _k_radio := 0.0, maximo := 4) -> Propulsor:
	var pr := Propulsor.new()
	pr.raiz = modelo
	pr.raza = raza_ if TONOS.has(raza_) else "cristal"
	pr.largo = tam * k_largo
	var tonos: Array = TONOS[pr.raza]
	var lista := Modelos.toberas(clave)
	for i in mini(lista.size(), maximo):
		var t: Vector4 = lista[i]
		pr.toberas.append(t * tam)
		var par: Array = []
		for capa in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = _llama()
			mi.material_override = _material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_instance_shader_parameter("c_nucleo", tonos[0])
			mi.set_instance_shader_parameter("c_funda", tonos[1])
			mi.set_instance_shader_parameter("c_borde", tonos[2])
			mi.set_instance_shader_parameter("p", Vector4(1.0, 1.0, ESTILO[pr.raza], float(i) * 0.37 + float(capa) * 0.5))
			mi.set_instance_shader_parameter("capa", float(capa))
			modelo.add_child(mi)
			par.append(mi)
		pr.llamas.append(par)
	pr.actualizar(1.0, 0.0)
	return pr


## empuje: 0 frena · 1 crucero · 2 acelera. Solo cambia el largo; `lateral` ya no tuerce nada
## (lo hace el alabeo del modelo).
func actualizar(empuje_: float, _lateral := 0.0, intensidad := 1.0) -> void:
	empuje = lerpf(empuje, empuje_, 0.15)
	var l := largo * (0.6 + 0.4 * empuje)
	for k in llamas.size():
		var t: Vector4 = toberas[k]
		var boca := Vector3(t.x, t.y, t.z - t.w * 0.2)
		var llama: MeshInstance3D = llamas[k][0]
		var funda: MeshInstance3D = llamas[k][1]
		llama.position = boca
		llama.scale = Vector3(t.w, t.w, l)
		funda.position = boca
		funda.scale = Vector3(t.w * 1.35, t.w * 1.35, l * 1.7)
		llama.set_instance_shader_parameter("p", Vector4(intensidad, empuje, ESTILO[raza], float(k) * 0.37))
		funda.set_instance_shader_parameter("p", Vector4(intensidad * 0.3, empuje, ESTILO[raza], float(k) * 0.37 + 0.5))


## La estela es la funda larga de cada llama (continua, pegada a la tobera): ya no suelta gas.
func estela(_part, _dt: float, _ritmo := 0.0, _k_tam := 1.0) -> void:
	pass


func quitar() -> void:
	for par in llamas:
		for mi in par:
			if is_instance_valid(mi):
				mi.queue_free()
	llamas.clear()
