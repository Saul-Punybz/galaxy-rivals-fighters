# GALACTIC RIVALS · FIGHTERS — CONTINUAR

Shooter vertical tipo danmaku, spin-off original del RTS Galactic Rivals (Frontera). Hecho en Godot 4.7.2 (GDScript, renderer Mobile, Metal en Mac).
- 6 naves jugables, 2 por raza: Heraldo y Catedral (Imperio Solar), Carroñero y Osario (Marchitos), Semilla y Gran Tronco (Brotes).
- De 1 a 3 jugadores cooperativos locales.
- 12 niveles con final.
- Firma del juego: injertos, roce y furia.

## CÓMO PROBAR

Abrir el juego (Mac):

```
/opt/homebrew/bin/godot --path ~/Downloads/_Projects/galaxy-rivals-fighters
```

Ir directo a un nivel, sin menús:

```
godot --path . -- --nave=heraldo --nivel=4
```

| Acción | Teclado | Gamepad |
|---|---|---|
| Mover | Flechas o WASD | Stick izquierdo o cruceta |
| Disparar (mantener) | Z o Espacio | A |
| Foco (lento, hitbox visible, arma concentrada) | Shift | Gatillos o hombros |
| Furia (cuando la barra está llena) | X o C | B o X |
| Pausa | Esc | Start |
| Entrar en la selección | Disparo | A (cada gamepad es otro jugador) |
| Pantalla completa | F | — |
| FPS y balas | F3 | — |
| Captura en `capturas/` | F12 | — |

Selección:
- Arriba y abajo cambian de fila; izquierda y derecha cambian raza, nave o dificultad.
- Disparo confirma y furia vuelve atrás.
- El jugador 1 elige la dificultad: ASISTIDO, NORMAL o DURO.
- Con 1 solo jugador, el teclado y el gamepad 0 manejan la misma nave.

## Modos de prueba (argumentos después de `--`)

- `--prueba` corre la batería de lógica sin ventana. Imprime PASA o FALLA por línea y un TOTAL; el código de salida es distinto de 0 si algo falla.
  - `perl -e 'alarm 600; exec @ARGV' godot --headless --path . -- --prueba`
- `--auto` pone a jugar al bot. Opciones:
  - `--nave=X` o `--raza=X`, `--naves=a,b,c`, `--jugadores=N`
  - `--rapido`, `--invencible`, `--hasta=N` (para al terminar el nivel N)
  - Al final imprime `RESULTADO nave= nivel= final= puntos= balas_max= errores=`.
- `--nivel=1..12`, `--jefe` (salta al jefe), `--final` (solo el final), `--dificultad=asistido|normal|duro`, `--stats` (contador desde el arranque). `--sin-intro` se acepta pero no hace nada: no hay intro que saltar.
- `--captura=S1,S2` (con ventana) guarda PNG a esos segundos de juego y sale.
  - `--pantalla=portada|seleccion|records|opciones|niveles` abre esa pantalla para capturarla.
  - `--pantalla=pausa` junto con `--nivel` pausa a los 6 s, guarda la captura y sale.
- `--tactil`: no está implementado (ver pendientes).

## Mapa de archivos

- `main.tscn` y `scripts/main.gd`: argumentos, pantallas (portada, niveles, récords, opciones, selección, carga, pausa, continuar, resultados) y capturas.
- `scripts/juego.gd`: el campo.
  - SubViewport 3D con cámara ortográfica inclinada; la lógica es 2D a 60 Hz.
  - Director de nivel, choques, recogidas, jefes y final.
- `scripts/balas.gd`: pools empaquetados y MultiMesh (enemigas, jugador, fichas). `scripts/rayos.gd`: láseres con aviso.
- `scripts/patrones.gd`: 18 patrones componibles.
- `scripts/catalogo.gd`: enemigos y jefes por datos (fases, piezas).
- `scripts/niveles.gd`: los 12 niveles generados por plantilla (acto, etapa, raza rival) y sus fondos.
- `scripts/jugador.gd`: las 6 naves, armas, foco, furias, pasivas e injertos.
- `scripts/enemigo.gd`: movimientos, armas, corrosión, curación, reanimar, jefes y muerte con `disolver`.
- `scripts/modelos.gd`: carga de `models/*.glb` con caché y figura de respaldo por código. `scripts/fondo.gd`: cielo, estrellas, planetas, asteroides, ruinas.
- `scripts/efectos.gd`: gas, luz y escombros en pool. `scripts/sfx.gd`: sonido y música sintetizados.
- `scripts/hud.gd`, `scripts/estilo.gd`, `scripts/seleccion.gd`, `scripts/pantallas.gd` (fondo vivo del menú).
- `scripts/bot.gd`: el bot de `--auto`.
- `scripts/datos.gd`: opciones, récords y progreso en `user://`.
- `scripts/pruebas.gd`: la batería de `--prueba`.
- `shaders/`: balas, rayo, gas, escudo, cielo, estrellas, y planet/disolver/soft_* de Frontera.
- `export_presets.cfg`: macOS, Windows, Android e iOS, sin llaves.

## Verificado

- `--prueba`: 152 pasan, 0 fallan.
- `--auto --invencible --rapido` de los 12 niveles con final: Heraldo llegó al FIN sin errores de script. Las demás razas están en el informe del commit siguiente.
- Visto en captura con ventana (Mac M4, 1280×720 lógicos):
  - portada y selección (con 2 jugadores);
  - nivel 1 con Heraldo, Catedral y Semilla;
  - jefe Plataforma (nivel 1, Osario);
  - Titán Catacumba (nivel 4, Heraldo);
  - pausa en el nivel 12.
- En esas capturas: 60 FPS con hasta ~160 balas en pantalla, y sin SHADER ERROR.

## NO verificado en pantalla

- Récords, opciones, la rejilla de niveles, continuar y game over. Pasan por la lógica de `--prueba` y `--auto`, pero no los vi.
- Niveles 2, 3 y 5 a 11, y los jefes Astillero, Núcleo, Pirámide, Corona, Ciudadela y Singularidad.
- La secuencia del FIN.
- Furias e injertos de todas las naves. El injerto solar sí se vio en el HUD.
- 3 jugadores en pantalla a la vez.
- Gamepad real: no hay gamepad conectado en las pruebas.
- Rendimiento con 2.000 balas reales en pantalla: el máximo medido en `--auto` fue ~1.200 (en headless).

## Pendientes

- Controles táctiles y HUD vertical de teléfono: solo hay un esqueleto (franjas arriba); no se dedicó tiempo.
- Pulido visual de los niveles 8 y 12 y del final.
- Revisar en captura los modelos pesados (`brotes_constructora`, las sembradoras, `custodios_piramide_doble`).
- Música: hay una pista sintetizada simple por nivel; falta mezclarla con calma.

## Qué falta para exportar a cada plataforma

| Plataforma | Falta |
|---|---|
| macOS | Plantillas de exportación de Godot 4.7.2; firma y notarización (Developer ID) para repartirlo |
| Windows | Plantillas de exportación; opcional: rcedit y firma de código |
| Android | Plantillas, Android SDK, JDK 17, keystore de release; controles táctiles |
| iOS | Plantillas, Xcode (ya está la 26.5), Team ID y perfil de aprovisionamiento; controles táctiles y HUD vertical |
