class_name PruebasMejoras
extends RefCounted
## Comprobaciones de figuras, rango, escudos y armas imperiales. `t` es la batería (t.ok, t._juego, t._fin).


static func correr(t: Pruebas) -> void:
	var j := t._juego(["osario"])
	var p: Jugador = j.jugadores[0]
	for tipo in ["arma", "apoyo", "escudo"]:
		p.subir_mejora(tipo)
	t.ok("con 3 figuras distintas el rango no sube", p.rango == 0 and p.colores.size() == 3)
	p.subir_mejora("bomba")
	t.ok("al juntar las 4 figuras sube el rango y empieza otra vuelta", p.rango == 1 and p.colores.is_empty())
	t._fin(j)
