# GALAXY RIVALS: FIGHTERS — CONTINUAR

Shooter vertical tipo danmaku, spin-off original del RTS Galactic Rivals (Frontera). Hecho en Godot 4.7.2 (GDScript, renderer Mobile, Metal en Mac).
- 6 naves jugables, 2 por raza: Heraldo y Catedral (Imperio Solar), Carroñero y Osario (Marchitos), Semilla y Gran Tronco (Brotes).
- De 1 a 3 jugadores cooperativos locales.
- 12 niveles con final.
- Firma del juego: injertos, roce y bomba con recarga.

## EN LÍNEA (17 dic) — https://galaxy-rivals-fighters.vercel.app
- Se juega en Chrome en computadora. **Sin teléfono** (faltan controles táctiles): ahí sale "Ábrelo en una computadora, en Chrome."
- Rehacer y subir: `blender -b --factory-startup -P herramientas/modelos_web.py -- models build/web_models` (solo si cambian modelos) → `zsh herramientas/construir_web.sh` → `rsync -a --exclude .vercel build/web/ build/galaxy-rivals-fighters/` → dentro de esa carpeta, `vercel deploy --prod --yes`. Plantillas web de Godot 4.7.2 ya instaladas.
- Modelos livianos: 594 MB → 90 MB, sin mallas rotas. El despliegue pesa 89 MB y el tope de Vercel Hobby por CLI es 100 MB.
- Cada persona nueva baja ~63 MB; con 100 GB al mes son ~1,600 cargas. Si se pasa, Vercel pausa la cuenta.
- **Respuesta (17 dic, Saul: "la reacción es muy lenta"):** en web el campo se dibuja a 900 líneas como máximo, calidad MEDIA, y baja solo si no llega a 52 FPS (`_ajustar_web` en `juego.gd`). De 39 a 73–90 FPS en su M4. Naves ~25 % menos de tiempo de cruce en todas las versiones (`cruce` en `jugador.gd`): Heraldo 1.6→1.2 s, Catedral 2.1→1.6. `--prueba`: 359 pasan. Balance de jefes sin volver a medir con esa velocidad. Falta que Saul lo sienta.
- Medir en línea: `?args=--auto --nave=tronco --nivel=2 --stats`. El paquete lleva su huella en el nombre, así cada versión nueva se baja sola.
- Página de entrada: `web_pagina/pagina.html` (nada se baja hasta darle a JUGAR).
- Visto en Chrome: menú, selección y nivel 1, sin errores en la consola; **Sin probar:** los demás niveles, Windows, otras computadoras, gamepad. La letra no es la del juego de escritorio (en web no hay fuentes del sistema).

## Reel de Fighters — PUBLICADO 17 dic en Instagram y Facebook
- instagram.com/buscasaul/reel/DhEJRDDvYww/ (31 s, etiqueta de IA). Lo publicó Claude por orden de Saul, también en su perfil de Facebook.
- Gancho: comentario real de Facebook ("Donde se puede jugar"), con nombre y foto de perfil visibles.
- **ManyChat activo** (@buscasaul, plan gratis): quien comente "galaxy" en ese reel de Instagram recibe un DM con botón y el link. **Tope gratis: 25 contactos.** No cubre los comentarios de Facebook.
- **Medido 18 dic (15 h):** 478 vistas (92 Instagram, 386 Facebook), 67 personas, 0 compartidos, 0 seguidores nuevos. ManyChat probado con un comentario real: 1 envío, 1 clic. Diagnóstico y propuesta para crecer: `ESTRATEGIA_REDES.md` (sin ejecutar).
- **TikTok @buscasaul (18 dic):** Claude publicó Titán, Contratiempo y Fighters. Enlaces, hashtags medidos y región en `ESTRATEGIA_REDES.md`. Investigación de creadores: `reports/Creadores de juegos con IA.md`.
- Rehacer el video: `python3 reel/preparar.py`, `montar_reel.py reel/reel.json` (skill instagram-reels-juegos) y `reel/final.sh`. Material y audio no van en git.

## ▶ PARA SEGUIR (15 dic, tarde) — pausado por Saul, se retoma después

**Ya en `main`** (`--prueba`: 359 pasan, 0 fallan):
- **Las 4 figuras:** al juntar una de cada color sube el `rango` (0..4) y cambia el arma de cada nave; se encienden en el HUD y se funden con la nave.
- **Osario:** rayo permanente que carga pegado a la misma unidad, descarga y repite; misiles de hueso con alcance completo. **Carroñero:** serpientes.
- **Brotes:** rayos de savia anchos y continuos (Semilla 2, Gran Tronco 3; más con el rango).
- **Imperio:** Heraldo y Catedral con armas por rango.
- **Escudos:** siempre visibles, 1 a 3 capas. Se empieza con 1 y solo se recarga con la mejora ESCUDO.

**A medias, en la rama `reto`** (subida, SIN verificar, sale de la base vieja `464d7d2`; se une a `main` sin choques de texto): que el jugador no se sienta indestructible. Trae más presión, golpes más fuertes, anillos como arcos, embestidas y `scripts/medir.gd` (`--medir=jefes|bots|parado|salida`).

Siguiente, en orden:
1. Unir `main` en `reto`, correr `--prueba` y quitar `defensa_medida` (suponía la defensa nueva, que ya está en `main`).
2. Metas en NORMAL: jugador parado muere en <25 s en el nivel 1; bot torpe pierde 1–2 vidas en el 1 y suele caer hacia el 3–4; bot bueno termina 1–4 perdiendo 1–3. Jefes: 30–50 s en el nivel 1 y 60–90 s en el 4 (ajustar `k_jefe`).
3. La falla intermitente "nivel N real: siempre hay salida": arreglar el juego, no la prueba.
4. Mirar Catedral en rangos 3 y 4 en captura. Remedir FPS: 59–60 a pantalla completa con todo, antes 87–95 (¿tope de vsync o bajón?).
5. Abrirle el juego a Saul y preguntarle por la velocidad de las balas y la carga del Osario.

## Versión de prueba 2 (15 dic, mañana)

**Versión de prueba 2 = commit "Versión de prueba 2".** `--prueba`: `TOTAL  228 pasan · 0 fallan`. FPS (nivel 4, Catedral, ~125 balas): 120 a 1280×720 y 87–95 a pantalla completa nativa 3024×1898 (Mac M4).

Bot medio, NORMAL, una corrida por caso (jefe nivel 1 / Titán nivel 4; 0 vidas perdidas y vacío ≤1,5 s en todas): Heraldo 36/62 s · Catedral 35/66 · Carroñero 56/42 · Osario 27/61 · Semilla 27/46 · Tronco 31/40.

**Modelos:** `models/` no está en el repo (`.gitignore`). Se llena copiando los 62 `.glb` de `frontera/models/` (proyecto Frontera). Para teléfono hará falta una versión reducida de esos modelos (menos polígonos y texturas más chicas).

### Patrones legibles (commit "Patrones legibles: ataques coordinados, rectos y con paso")

- **Director de ataques** (`Juego.pedir_ataque`): los enemigos piden permiso; máximo 1 ataque vivo en niveles 1–2 y en ASISTIDO, 2 en NORMAL desde el nivel 3 y 3 en DURO. Uno nuevo espera a que el anterior baje el 35 % del alto, más un respiro de 1 s. Una formación ataca como una sola (`grupo`, 2,5 s entre ataques del mismo grupo).
- **Tope de balas que no recorta:** se decide antes de empezar (`tope_balas()`: 20 / 30 / 40 / 50 por tramo de niveles, 45 con jefe).
- **Formas** (`Patrones.forma_de` / `disparar_forma`): cada tipo común usa una sola (LINEA, PAR, ABANICO3/5, ANILLO, MURO con hueco de 2,5 naves, CRUZ, RAYO), balas rectas y rápidas (`v_forma`). En NORMAL y ASISTIDO todo va recto (`juego.curvas` solo en DURO).
- **Aviso de 0,5 s** (jefes 0,6) con la dirección fijada al empezarlo: boca encendida y tres puntos hacia donde sale.
- **Jefes:** un patrón a la vez (sesión de aviso, 1,2 s de ataque y respiro).
- **Límites:** máximo 9 enemigos comunes y 2 fichas en pantalla.
- **Bala marchita:** gota con punta y estela casi recta; explosiones marchitas más chicas y oscuras.
- **Bot medio:** reacciona cada 0,25–0,35 s y toma como golpe la mitad del ancho visible de su nave.
- **`--prueba` del nivel real** (`_prueba_nivel_real`): niveles 1–4 en NORMAL, 16:9, 45 s de oleadas y 30 s de jefe. Comprueba el tope, los ataques vivos, las balas rectas, una salida de 2 s para la Catedral (`_hay_salida`) y el máximo de 9 comunes.

### Qué hay en la versión de prueba 2

- **Pantalla y estilo:** campo que llena la ventana (`GR.fijar_campo`, `GR.rect_plano`), cámara en perspectiva (pitch 68, FOV 17), HUD mínimo, glow con umbral 1.05, fondo por nivel (`fondo.gd`: ARTE, gas, planeta, atmósfera, estructuras lejanas, rocas procedurales).
- **Naves:** casco con puntos (ligeras 100, pesadas 150) con barra abajo a la izquierda, grietas y alarma bajo 30 %; nunca se muere de un golpe con el casco lleno. Esquiva con 2 cargas (C, doble toque o B en el mando). Propulsores por tobera real (`Modelos.TOBERAS_MANO`, `propulsor.gd`, `vfx_llama.gdshader`). Cruce del campo: ligeras ~1.6 s, pesadas ~2.1 s.
- **Imperio:** rayo "solar" (`rayo.gdshader`, estado.x = 2; `r["estilo"] = "solar"`): haces trenzados, filo naranja, cuerpo dorado translúcido, núcleo claro, extremos que se desvanecen. Lo usan la bomba (columna ≤18 % del campo, 0,25 s de aviso, onda lateral que borra balas, se adelgaza con brasas), el rayo cargado de la Catedral (estrecho, retroceso leve) y el foco de Heraldo y Catedral. La carga ya no pone una estrella: hilos hacia el orbe y la proa, el casco se enciende por etapas.
- **Bomba contra jefes:** quita una parte fija de la fase (~22 %; Imperio 16 % al golpe más la columna), sin que la absorban las piezas (`Enemigo.golpe_bomba`). La columna imperial sigue a la nave (`r["sigue_j"]`) y la flanquea una cortina continua de gas.
- **APOYO protege:** después del escudo, un acompañante absorbe el golpe, estalla donde estaba y su ficha queda flotando para recuperarla.
- **Claridad:** clave `calma` en `fondo.gd` ARTE (0.8 por defecto, 0.55 en el nivel 1): cielo, gas y planeta más oscuros y menos saturados. Explosiones marchitas más oscuras y cortas.
- **Fichas:** la ficha de mejora rota ARMA → APOYO → ESCUDO → BOMBA cada 1,5 s, baja despacio y parpadea antes de cambiar; fichas que caen juntas se separan. Ítem de reparación (+25 de casco, cruz blanca): solo de enemigos grandes, 35 %, máximo 2 a la vez.
- **Espacio para evadir:** `Patrones.paso_min()` (~338 px) en muros, rejillas, anillos y cortinas; `--prueba` comprueba que cada patrón deja camino. Tope de balas por nivel (`juego.tope_fuego()`), turnos de disparo entre enemigos y pausas en los jefes.
- **HUD:** la parte de abajo a la izquierda se vuelve casi transparente cuando la nave pasa por encima. Barra del jefe arriba con franja oscura.
- **Balance (NORMAL):** vidas 3 (asistido 5, duro 2); `DIFICULTAD.jefe` 7.7; `VIDA_JEFE` por clave; `k_jefe` por nave en `Jugador.NAVES`.
- **Datos:** con `--auto`, `--captura` y las vitrinas no se escriben récords ni progreso (`Datos.solo_lectura`).

### Pendiente (en orden)

1. Proyectiles más compactos en todas las naves (punta, cuerpo, estela corta); ARMA 4 de la Catedral se ve borroso: más bocas, no más ancho.
2. Jefes con ataques anunciados y una salida que se aprende (hoy solo pausan 1,3 s de cada 4,5 s).
3. Balance: corridas sueltas del bot son ruidosas; Osario en el nivel 4 y Carroñero en el 1 se salen del rango a veces. Usar medianas de 3 (`bot3.py`).
4. Revisar en captura la estrella/aguja del Heraldo y los destellos de Osario y Tronco con la regla "ningún destello tapa la nave ni quema a blanco".
5. Franja negra en 16:10 y 21:9: sin ver (en 16:9 está bien).
6. Menús (selección de facción y nave): los lleva otro hilo de trabajo.
7. Lo de siempre: teléfono (táctil, HUD vertical, modelos reducidos), música, niveles 8 y 12 y el final con el campo ancho.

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
| Bomba (cuando el anillo está lleno) | X | X |
| Esquiva (2 cargas, se recargan) | C o doble toque de dirección | B |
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
- Vitrinas para revisar efectos (con ventana y `--captura`): `--vitrina-armas` y `--vitrina-titan=imperio|marchitos|brotes`, con `--nave=`, `--arma=N`, `--apoyo=N`, `--fase=N`, `--bomba=S` (segundo en que la usa), `--foco`, `--sin-fuego`, `--casco=N` (%), `--esquivar`, `--ciclo-carga` (Catedral: carga 1,6 s y suelta).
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

## Verificado (versión de prueba 1; la 2 está arriba)

- `--prueba` de entonces: 152 pasan, 0 fallan.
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
