class_name GR
extends RefCounted
## Constantes comunes de Galaxy Rivals: Fighters: medidas del campo, paso del campo lógico (2D)
## al mundo 3D, colores de facción y el orden de rivales de la campaña.
##
## Campo lógico: 630 x 840 unidades ("px"), origen arriba a la izquierda, y crece hacia abajo.
## Mundo 3D: plano XZ, la cámara mira casi en vertical (inclinada PITCH grados); el frente de los
## modelos es -Z (arriba en pantalla).

## El ancho del campo se adapta al aspecto de la pantalla (16:9 en la Mac = 1493); el alto es fijo.
static var ANCHO := 630.0
const ALTO := 840.0
const K := 0.05                       # unidades del mundo por px lógico (en X)
const ESC_ENEMIGO := 2.0              # los enemigos comunes se ven así de más grandes que su tam de catálogo
const ESC_R := 1.7                    # y su radio de choque crece esto
const PITCH := 68.0                   # inclinación de la cámara (grados desde la horizontal)
const FOV := 17.0                     # campo de visión vertical de la cámara en perspectiva
## Cámara en perspectiva: un punto lógico (x, y) a la altura h se coloca exactamente sobre el
## rayo que pasa por su sitio en pantalla, así la jugada se lee sin distorsión.
static var cam_pos := Vector3.ZERO
static var _th := 0.0                 # tan(FOV/2)
static var _sp := 0.0
static var _cp := 0.0


static func fijar_campo(aspecto: float) -> void:
	ANCHO = clampf(ALTO * aspecto, 470.0, 1700.0)
	_preparar_camara()


static func _preparar_camara() -> void:
	_th = tan(deg_to_rad(FOV * 0.5))
	_sp = sin(deg_to_rad(PITCH))
	_cp = cos(deg_to_rad(PITCH))
	var d := ALTO * K * 0.5 / _th
	cam_pos = Vector3(0, d * _sp, d * _cp)
const PASO := 1.0 / 60.0              # la lógica corre a 60 Hz fijo

const IMPERIO := "imperio"
const MARCHITOS := "marchitos"
const BROTES := "brotes"
const NEUTRAL := "neutral"
const RAZAS := [IMPERIO, MARCHITOS, BROTES]

const NOMBRE_RAZA := {IMPERIO: "IMPERIO SOLAR", MARCHITOS: "MARCHITOS", BROTES: "BROTES", NEUTRAL: "NEUTRALES"}
const NAVE_JUGADOR := {IMPERIO: "heraldo", MARCHITOS: "carronero", BROTES: "semilla"}
const NOMBRE_NAVE := {"heraldo": "HERALDO", "carronero": "CARROÑERO", "semilla": "SEMILLA"}

## Colores por facción: [principal, secundario] (las balas usan los dos)
const COLOR := {
	IMPERIO: [Color(1.0, 0.74, 0.22), Color(1.0, 0.48, 0.10)],
	MARCHITOS: [Color(0.68, 0.26, 1.0), Color(0.48, 0.30, 1.0)],
	BROTES: [Color(1.0, 0.16, 0.14), Color(1.0, 0.38, 0.62)],
	"custodios": [Color(0.15, 1.0, 0.55), Color(0.05, 0.75, 0.45)],
	"cristal": [Color(0.35, 0.68, 1.0), Color(0.62, 0.86, 1.0)],
	"roca": [Color(0.78, 0.72, 0.62), Color(0.5, 0.45, 0.4)],
}
const UI_COLOR := {IMPERIO: Color(1.0, 0.72, 0.25), MARCHITOS: Color(0.70, 0.40, 1.0), BROTES: Color(1.0, 0.32, 0.45)}

static var _zs := -1.0


## Escala en Z para que la inclinación de la cámara no achate el campo
## Rectángulo del plano XZ a la altura h que cubre todo el encuadre (con margen, en fracción),
## para el cielo y las capas del fondo: sirve para cualquier aspecto de pantalla.
static func rect_plano(h: float, margen := 0.25) -> Rect2:
	var mx := ANCHO * margen
	var my := ALTO * margen
	var r := Rect2()
	var primero := true
	for p in [Vector2(-mx, -my), Vector2(ANCHO + mx, -my), Vector2(-mx, ALTO + my), Vector2(ANCHO + mx, ALTO + my)]:
		var w := a3d(p, h)
		var q := Vector2(w.x, w.z)
		if primero:
			r = Rect2(q, Vector2.ZERO)
			primero = false
		else:
			r = r.expand(q)
	return r


static func zs() -> float:
	if _zs < 0.0:
		_zs = K / sin(deg_to_rad(PITCH))
	return _zs


static func a3d(p: Vector2, h := 0.0) -> Vector3:
	if _th == 0.0:
		_preparar_camara()
	var u := (p.x - ANCHO * 0.5) / (ALTO * 0.5) * _th
	var v := -(p.y - ALTO * 0.5) / (ALTO * 0.5) * _th
	var dy := -_sp + _cp * v
	if dy > -0.02:
		dy = -0.02
	var t := (h - cam_pos.y) / dy
	return Vector3(u * t, h, cam_pos.z + (-_cp - _sp * v) * t)


## Recorta un segmento (origen, dirección, largo) para que no se salga mucho del campo
static func recortar(a: Vector2, f: Vector2, largo: float, margen := 120.0) -> float:
	var l := largo
	if f.y < -0.001:
		l = minf(l, (a.y + margen) / -f.y)
	elif f.y > 0.001:
		l = minf(l, (ALTO + margen - a.y) / f.y)
	if f.x < -0.001:
		l = minf(l, (a.x + margen) / -f.x)
	elif f.x > 0.001:
		l = minf(l, (ANCHO + margen - a.x) / f.x)
	return maxf(l, 0.0)


static func dentro(p: Vector2, margen := 0.0) -> bool:
	return p.x > -margen and p.x < ANCHO + margen and p.y > -margen and p.y < ALTO + margen


## Rivales de la campaña según la raza del jugador 1: las otras dos (en el orden Imperio,
## Marchitos, Brotes) y al final los Neutrales.
static func rivales(raza_j1: String) -> Array:
	var out: Array = []
	for r in RAZAS:
		if r != raza_j1:
			out.append(r)
	out.append(NEUTRAL)
	return out


static func es_movil() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
