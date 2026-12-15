class_name GR
extends RefCounted
## Constantes comunes de Galactic Rivals · Fighters: medidas del campo, paso del campo lógico (2D)
## al mundo 3D, colores de facción y el orden de rivales de la campaña.
##
## Campo lógico: 630 x 840 unidades ("px"), origen arriba a la izquierda, y crece hacia abajo.
## Mundo 3D: plano XZ, la cámara mira casi en vertical (inclinada PITCH grados); el frente de los
## modelos es -Z (arriba en pantalla).

const ANCHO := 630.0
const ALTO := 840.0
const K := 0.05                       # unidades del mundo por px lógico (en X)
const PITCH := 78.0                   # inclinación de la cámara (grados desde la horizontal)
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
}
const UI_COLOR := {IMPERIO: Color(1.0, 0.72, 0.25), MARCHITOS: Color(0.70, 0.40, 1.0), BROTES: Color(1.0, 0.32, 0.45)}

static var _zs := -1.0


## Escala en Z para que la inclinación de la cámara no achate el campo
static func zs() -> float:
	if _zs < 0.0:
		_zs = K / sin(deg_to_rad(PITCH))
	return _zs


static func a3d(p: Vector2, h := 0.0) -> Vector3:
	# un punto a la altura h se corre en Z para caer en el mismo sitio de la pantalla
	return Vector3((p.x - ANCHO * 0.5) * K, h, (p.y - ALTO * 0.5) * zs() + h / tan(deg_to_rad(PITCH)))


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
