# GALAXY RIVALS: FIGHTERS — CONTINUAR

Shooter vertical tipo danmaku, spin-off original del RTS Galactic Rivals (Frontera). Hecho en Godot 4.7.2 (GDScript, renderer Mobile, Metal en Mac).
- 6 naves jugables, 2 por raza: Heraldo y Catedral (Imperio Solar), Carroñero y Osario (Marchitos), Semilla y Gran Tronco (Brotes).
- De 1 a 3 jugadores cooperativos locales.
- 12 niveles con final.
- Firma del juego: injertos, roce y bomba con recarga.

## ▶ PARA SEGUIR (15 dic)

**Versión de prueba 1 jugable = commit `df4604b`.** Lo de abajo está en el commit "En curso: versión de prueba 2 (sin terminar)".

`--prueba` ahora mismo: **`TOTAL  177 pasan · 0 fallan`** (exit 0).

### Hecho para la versión de prueba 2 (pasa `--prueba`; NADA de esto se ha visto en captura todavía)

- **Nombre GALAXY RIVALS: FIGHTERS:** portada, `config/name`, export_presets (id `pro.saulgonzalez.galaxyrivalsfighters`) y este archivo.
- **Naves y disparos más grandes** (`jugador.gd`):
  - `tam` 3.5–3.7 en las ligeras y 4.9–5.0 en las pesadas.
  - Constante `ESC` = 1.55: bocas, radio de bala y ancho de rayos.
  - Hitbox un 25 % más chica.
  - Alabeo al moverse de lado.
- **4 mejoras** (ARMA, APOYO, ESCUDO, BOMBA, de 0 a 4 cada una; `Jugador.mejoras`, `subir_mejora`, `perder_mejora`):
  - `potencia` = 1 + ARMA.
  - APOYO = Chispas, Despojos o Polen con disparo propio (`_crear_drones`, `_paso_drones`).
  - ESCUDO = capas que se regeneran; color por raza (cristal, hueso, savia).
  - Al perder una vida se cae un nivel de la mejora más alta, que queda flotando unos 4,5 s (`Juego.soltar_mejora`).
  - Las fichas tienen forma y color por tipo (`Juego._soltar`).
- **Bomba con recarga** (`activar_furia` + `Juego.bomba`):
  - Empieza cargada; se recarga en 28 s, 3 s menos por nivel de BOMBA.
  - Rozar balas y destruir enemigos aceleran la recarga.
  - Al usarla: borra las balas, daña todo, da invulnerabilidad, suelta gas de la raza, cámara lenta y vibración del mando.
- **Densidad sin tramos vacíos** (`Juego._medir_y_rellenar`):
  - Entran formaciones de relleno cuando hay pocos enemigos.
  - Mide `vacio_max` y `balas_media`.
- **Peligros de escenario** (`Juego._peligros`, `Niveles.PELIGROS`): asteroides destruibles que sueltan fichas, nubes de gas y tormentas de viento.
- **Cadena de destrucciones y medallas** (SIN GOLPE / SIN BOMBA, con puntos extra): `dar_medallas`, tabla de resultados.
- **Vida extra** cada 250.000 puntos.
- **NORMAL ganable** (`Juego.DIFICULTAD`):

  | | Velocidad de balas | Vidas | Otros |
  |---|---|---|---|
  | NORMAL | 0.47 | 5 | tope de balas apuntadas por segundo (`cupo_apuntado`); daño del jugador ×1.7; escudo inicial de 1 capa |
  | ASISTIDO | 0.36 | 7 | — |
  | DURO | 0.95 | 3 | — |

  - Las balas enemigas se ven ×1.5, con núcleo blanco y halo de color (`bala_enemiga.gdshader`).
- **Bot medio** (`Bot.habil` = 0.5 sin `--invencible`): decide con retardo y a veces se equivoca. En `--auto` imprime `vidas_perdidas`, `jefe=Ns`, `vacio_max` y `balas_media` por nivel.
  - Primera tanda, con la vida anterior de los jefes: las 6 naves pasan los niveles 1 y 4 en NORMAL perdiendo 0–1 vidas, con `vacio_max` ≤ 2,0 s; pero los jefes caían en 9–21 s.
  - Después subí la vida de los jefes (`"jefe": 4.4`). Volví a medir solo 3 naves (las otras 3 sin medir con el valor nuevo):

    | Nave | Jefe nivel 1 | Jefe nivel 4 |
    |---|---|---|
    | Heraldo | 11 s | 35 s |
    | Osario | 24 s | 28 s |
    | Tronco | 26 s | 62 s |

  - Pendiente: subir un poco más hacia 60–90 s en el nivel 4 y volver a correr las 6.
- **Selección FACCIÓN → NAVE → DIFICULTAD** (`scripts/elegir.gd`, nuevo):
  - Teclado, gamepad y ratón; Esc vuelve un paso; guarda la última nave (`Datos.ultima_nave`).
  - El cooperativo viejo queda en la portada como COOPERATIVO (`seleccion.gd`).
  - `--prueba` recorre portada → JUGAR → facción → nave → dificultad con teclas para las 6 naves.
- **Estilo moderno (a medias, código escrito pero sin ver en pantalla):**
  - El campo llena la ventana: `GR.fijar_campo(aspecto)`, el ancho sale del aspecto (16:9 = 1493).
  - Cámara en perspectiva: `GR.a3d` proyecta exacto sobre el rayo de cámara; `balas._llenar` y `rayos.dibujar` ya la usan.
  - HUD mínimo superpuesto (`hud.gd` reescrito: puntos arriba, rombos de vida, píldoras de mejoras, anillo de bomba, barra fina del jefe, viñeta).
  - Glow y ajuste de color, luz de contraluz, fondos más vivos, planetas más grandes.
  - Fuentes y botones modernos (`estilo.gd`); fundido entre pantallas.

### A medias o sin verificar (lo primero mañana)

1. **Corrida con ventana y capturas** de portada, selección, nivel 1 y jefe del nivel 4. Es probable que haga falta ajustar:
   - la cámara en perspectiva (FOV 17 y PITCH 68 en `gr.gd`): que el cielo y las capas cubran el encuadre;
   - el tamaño real de las naves;
   - el HUD nuevo;
   - el brillo de las balas.
2. **Titán blanco** (Catacumba lavado): sin revisar. Mirar los materiales en `modelos.gd` (`_cargar`) y la exposición; revisar los 3 titanes y los edificios jefe.
3. **Fondo 3D por capas:** está el existente con colores más vivos. Faltan bancos de gas con color y estructuras lejanas.
4. **Menús animados:**
   - portada con flotas y cámara que deriva (hoy `pantallas.gd` tiene 3 naves a la deriva);
   - deslizar entre pasos (hoy solo hay fundido y entrada de tarjetas).
5. **Patrones al campo ancho:** enemigos que entran por los lados (hoy las formaciones usan fracciones del ancho).
6. Revisar con el bot medio la vida de los jefes de las 6 naves (objetivo: Titán del nivel 4 en 60–90 s).

### Lista completa de lo pedido que falta (en orden)

1. Naves y ataques grandes: hecho en código, sin ver.
2. 4 mejoras × 4 niveles: hecho, probado en `--prueba`.
3. Bomba con recarga: hecha, probada.
4. Más enemigos sin tramos vacíos: hecho (vacío máximo ≤ 2,0 s medido).
5. NORMAL ganable y ASISTIDO suave: hecho. Falta afinar la vida de los jefes y correr las 6 naves de nuevo.
6. Selección FACCIÓN → NAVE a prueba de fallos: hecha y probada en `--prueba`; sin captura.
7. Estilo moderno (pantalla completa, HUD mínimo, perspectiva, color y brillo, menús animados, Titán blanco): a medias, ver arriba.
8. Nombre GALAXY RIVALS: FIGHTERS: hecho.
9. 12 niveles en 3 actos + final + progreso guardado:
   - existen y el bot `--invencible` los terminó con las 3 razas, en la versión de prueba 1;
   - falta pulir los niveles 8 y 12 y el final, y volver a correrlos con el campo ancho.
10. Mecánicas: tabla de estado abajo.
11. Después:
    - Expedición roguelite, desbloqueos;
    - música mejor, repetición (replays);
    - teléfono (táctil y HUD vertical), Windows/Steam Deck;
    - demo, reto diario y cooperativo en línea.

### Mecánicas: estado

| Mecánica | Estado |
|---|---|
| Injertos montados y visibles | hecho, probado en `--prueba`; la pieza visible no se ha vuelto a ver con las naves grandes |
| Roce con multiplicador | hecho, probado |
| Cadena de destrucciones | hecha, sin ver |
| Modo foco | hecho, probado |
| Pasivas de cada nave | hechas, probadas |
| Enemigos élite | hechos, vistos en la versión de prueba 1 |
| Partes destruibles en jefes y edificios | hechas, probadas |
| Fichas de puntos que se imantan | hechas, probadas |
| Cancelación de balas en puntos | hecha, probada |
| Chispa de rescate en cooperativo | hecha, sin ver |
| Medallas sin golpe / sin bomba | hechas, sin ver |
| Apresadoras que frenan | hechas, probadas |
| Marchitos que se reaniman | hechos, probados |
| Brotes que se curan | hechos, probados |
| Asteroides destruibles | hechos, sin ver |
| Nubes de gas | hechas, sin ver |
| Tormentas | hechas, sin ver |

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
| Bomba (cuando el anillo está lleno) | X o C | B o X |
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
