# Snipboard

Juego de sniper 3D en primera persona, con todo el mundo hecho de carton, para Android en horizontal.
Misiones de sigilo estilo Hitman / Silent Assassin, campo de tiro contra bots y multijugador LAN (Duelo 1v1 y FFA 4, proximamente).

**Estado actual: v1.0 · jugable en el navegador (GitHub Pages).**

**Jugar en el navegador:** https://jdrl33.github.io/snipboard/ (se actualiza solo en cada push; no hace falta instalar nada). En movil, gira el telefono en horizontal; en PC se juega con raton y teclado (WASD, clic para apuntar/disparar, clic derecho o Z para la mira).

 La web y el APK abren el menu principal (diorama de carton animado con franco, diana, lata, molino, nubes y sol de papel; toca la pantalla o pulsa espacio para disparar a la diana).

### NUEVO EN v1.0

- **MODO HISTORIA (6 misiones en 3 actos)**: sustituye al tablero de expedientes por una campaña con tablero de capitulos y bloqueo progresivo (se desbloquea la siguiente mision al superarla). Seis localizaciones distintas con paletas y decorado propios: Villa Carton (atardecer), Villa Carton de noche, Invernadero Real, Puerto de Carton, Museo de Carton y Azotea del Archivo. Cada mision tiene objetivo, ruta del objetivo, guardias extra, informe de inteligencia y nota final (rango y mejor puntuacion guardados).
- **CINEMATICAS estilo AAA**: cada mision arranca con una secuencia de 3 planos de camara con franjas de cine (letterbox), tarjeta de titulo del acto, subtitulos con efecto maquina de escribir y boton SALTAR. Se pueden desactivar en Opciones.
- **SELECCION DE PERSONAJES**: 6 agentes de carton (KRAFT, POLAR, RUBI, MOSTAZA, NOCHE, HUESO) con vista previa dibujada, titulo, descripcion y paleta de rifle y traje aplicada en todos los modos.
- **SELECCION DE MAPAS EN DUELO**: PUEBLO (clasico), PUERTO (muelles, contenedores, gruas, farolas) y DESIERTO (cactus, rocas, dunas). Cada mapa cambia cielo, ambiente, suelo, casas y decorado, con la misma mecanica 1 vs 1.
- **MENU DE PAUSA con pestana de OPCIONES**: boton II / ESC / P durante la partida (o de la HUD). Pestana PAUSA con controles, reanudar, reiniciar y salir. Pestana OPCIONES con sensibilidad, sensibilidad de mira, campo de vision, volumen general, musica y efectos, invertir eje Y, vibracion, aviso laser, cinematicas, dificultad y personaje. Todo se guarda automaticamente (`user://snipboard.cfg`).
- **Balas contra paredes**: los disparos del jugador y de los rivales se detienen en muros, cajas, barriles y arboles con impacto de carton (agujero, astillas y destello); ya no atraviesan coberturas. Las trazadoras tambien se cortan en la pared.
- **Opciones tambien en el menu principal** (setas y sliders en tarjeta OPCIONES).

### DUELO SNIPER (1 vs 1, 3 mapas de cartón)

El boton principal **DUELO SNIPER** lanza un duelo 1 contra 1 en un pueblo de carton mucho mas grande que la plaza (92 x 90 m): 12 casas con ventanas y puertas, iglesia con campanario y reloj, plaza con fuente, pozo, puestos, carros, muros bajos, cajas, barriles, farolas, arboles y calles con grafo de navegacion.

- Solo hay **dos francotiradores**: tu y un unico rival. Empiezas en el extremo sur del pueblo mirando a la iglesia; el rival vigila desde el campanario con un brillo dorado en la mira y un laser rojo que te avisa cuando va a disparar.
- **IA de francotirador**: otea desde el campanario, te detecta por linea de vision, apunta (1,35 s con brillo y laser), dispara con cierta probabilidad de acierto y recarga; si te escondes y aguanta 15 s sin verte, **baja del campanario a buscarte** por las calles (grafo BFS), te detecta en el suelo y dispara; si te pierde vuelve a subir al campanario.
- **Cubrirte importa**: agachado o en movimiento reduce su probabilidad de acierto; los muros, cajas y casas cortan la linea de vision y el laser. Tienes 3 corazones.
- **Duelo a 180 segundos**: +1000 por abatir al rival, +1500 si es a la cabeza (la cabeza asoma sobre el parapeto del campanario). HUD con RIVAL 0/1, reloj y puntos; avisos de "¡TE HA VISTO!", "¡BAJA A BUSCARTE!" y feed de eventos.
- Panel final **¡DUELO GANADO!** o **DERROTA** con rival abatido, puntos, precision y REINTENTAR / MENU.

### MISIONES SIGILOSAS (v0.8, estilo Hitman / Silent Assassin)

El boton principal **MISIONES SIGILOSAS** abre un tablero con tres expedientes en una villa-jardin grande de carton (52 x 41 m: fachada de mansion al norte, plaza con fuente, invernadero, piscina, gazebo, furgoneta de extraccion):

1. **EL BARON**: elimina al Baron de Carton, que pasea por la terraza y se detiene junto a la fuente.
2. **LA VALIJA**: destruye de un disparo la valija confidencial sobre el pedestal de la plaza.
3. **EL DOCTOR**: elimina al Doctor, que ronda el jardin este entre el invernadero y la piscina.

- **Guardias con vision, sospecha y alarma**: cada guardia patrulla con un cono de vision; si te ve, la barra de sospecha sube (primero "?", luego "!"). Al descubrirte o al oir un disparo cerca se activa la alarma global y los guardias pasan a buscar y disparar. Los disparos lejanos solo hacen investigar.
- **Civiles**: si ven el arma, un cadaver o el objetivo caer, gritan y alertan a la seguridad. Los cuerpos quedan en el suelo y los guardias que los descubren dan la alarma.
- **Escondites**: seis zonas de arbustos marcan "OCULTO" en el HUD. Mientras estas oculto los guardias no te ven (salvo que esten en alerta y muy cerca). El objetivo tambien escapa si oye disparos cerca.
- **Extraccion**: cumplido el objetivo, el HUD marca "ESCAPA A LA FURGONETA"; llega al circulo verde junto a la furgoneta del suroeste para cerrar la mision.
- **Valoracion final**: *ASESINO SILENCIOSO* (sin alarma, sin bajas colaterales, sin cuerpos descubiertos y objetivo a la cabeza), *PROFESIONAL* (sin alarma) o *BRUTO*, con bonificaciones de puntos por silencio, limpieza y tiempo. El panel final permite reintentar o pasar a **SIGUIENTE** expediente.
- HUD de mision: expediente, objetivo, reloj, estado (EN CALMA / SOSPECHA / ALERTA / OCULTO), barra de sospecha, informe de inteligencia y avisos centrales.

### 1 JUGADOR · CAMPO DE TIRO

El boton **1 JUGADOR** lanza el modo FPS de francotiradores contra bots en una plaza de carton grande (32 x 28 m) con muros y coberturas para esconderse:

- Vista en primera persona con movimiento libre: **mitad izquierda** de la pantalla es un joystick virtual para moverte (o **WASD / flechas**, **Mayus** para esprintar). **Mitad derecha** apunta arrastrando; un toque rapido dispara. Botones en pantalla: **DISPARAR** rojo a la izquierda y a la derecha, **RECARGA** y **MIRA** a la derecha (tambien espacio para disparar, clic derecho / Z para la mira, R para recargar); **SALIR** vuelve al menu.
- Disparo de francotirador: sin mira el tiro se dispersa (mas aun en movimiento); con la mira es preciso al centro. Botones y joystick se dibujan en pantalla.
- **Coberturas automaticas**: al acercarte a cajas, barriles o paredes te agachas solo (la camara baja); al llegar al borde de una pared te arrimas hacia su centro para quedar tapado. Agachado tras un muro los bots no te ven.
- **Bots con vision real**: aparecen lejos y fuera de tu vista (tampoco ellos te ven al salir), patrullan la plaza sin perseguirte y solo te van a buscar cuando entran en su cono de vision; si te pierden vuelven a buscar cerca de donde te vieron. Disparan trazadoras de carton con aviso "!"; +100 por cuerpo, +150 a la cabeza.
- Estilo Call of Duty: feed de bajas arriba a la derecha ("TU > SARGENTO +150"), medallas en el centro (¡A LA CABEZA!, DOBLE BAJA, TRIPLE BAJA, RACHA x3...), tarjeta de arma con municion, vidas que se regeneran si te cubres unos segundos, y dificultad creciente con cada baja.
- **Diorama completo en 360°**: cielo de cartón, colinas, pinos y cercas en los cuatro lados de la plaza (antes los laterales y la parte trasera quedaban vacíos). Todos los recortes (banderines, bots, casas, nubes, decorado) muestran su color también por detrás, con contorno de tinta, en vez de verse negros.
- Panel de fin de ronda (VICTORIA o DERROTA) con bajas, puntos y precision, OTRA VEZ y MENU.
- DUELO LAN y FFA LAN siguen mostrando el aviso de "proximamente".
- Version web: cada push a `main` exporta el juego a HTML5/WebGL (sin hilos, compatible con GitHub Pages) y lo publica automaticamente en el enlace de arriba con el workflow `.github/workflows/web.yml`.

## Tecnologia

- Godot 4.8 (GDScript), render Compatibility (OpenGL) para maxima compatibilidad en moviles.
- Android: orientacion `sensor_landscape`, paquete `com.snipboard.game`, arm64-v8a.
- Todo el arte es procedural y vive en el repositorio:
  - `art.gd`: paleta, texturas de carton, materiales con contorno de tinta, recortables y modelos.
  - `diorama.gd`: escena 3D en capas del menu, animacion ambiental y efectos de disparo.
  - `arena.gd`: escenario 3D del modo 1 jugador (plaza de carton, coberturas, bots que patrullan y disparan, trazadoras y efectos).
  - `stealth.gd`: villa-jardin y logica de las misiones sigilosas (objetivos, guardias, civiles, sospecha, alarma, escondites, extraccion y valoracion).
  - `duel.gd`: pueblo grande del duelo 1v1 (casas, iglesia con campanario, plaza y calles), rival francotirador con IA de campanario/caza y efectos de laser, brillo y trazadoras.
  - `story.gd`: datos de la campana (localizaciones, actos, 6 misiones y cinematicas).
  - `settings.gd`: ajustes persistentes (autoload Settings) y progreso de la historia.
  - `characters.gd`: los 6 agentes seleccionables y sus paletas.
  - `game.gd`: logica FPS (movimiento y colision, joystick, apuntado, mira, disparo con dispersion, vida regenerable, feed de bajas, medallas, HUD, pausa/opciones, cinematicas y fin de ronda).
  - `main.gd`: menu, interfaz dibujada a medida (logotipo, panel, botones, marcador), audio y cambio de escena.
  - `shaders/`: carton con contorno tipo dibujo, recortes, silueta de tinta y mascara de mira.
  - `assets/`: fuentes (Luckiest Guy, Russo One) y efectos de sonido generados por codigo.
- Fuentes bajo licencia Apache 2.0 y SIL OFL (ver `assets/fonts/`).

## Compilacion

Cada push a `main` lanza GitHub Actions (`.github/workflows/android.yml`), que:

1. Usa Java 17 y el Android SDK preinstalado del runner (build-tools 36.1.0, android-36).
2. Descarga Godot 4.8 y sus plantillas de exportacion.
3. Importa el proyecto y exporta el APK de debug firmado.
4. Lo sube como artifact y lo publica en la Release `test-apk`.

Descarga directa del ultimo APK de prueba:

https://github.com/JDRL33/snipboard/releases/download/test-apk/snipboard-test.apk

En el movil: abrir el enlace, permitir instalar apps de origenes desconocidos e instalar.

## Probar en local

Con Godot 4.8 abrir `project.godot` y pulsar F5. Para exportar a Android hace falta el SDK y las plantillas (lo hace el workflow).

Argumentos utiles despues de `--` (solo para pruebas):

- `--screenshot=ruta.png --shot-frame=20`: guarda una captura y sale.
- `--qa --qa-shot --qa-step=0.135 --shot-frame=16`: congela la animacion y dispara en el fotograma 10.
- `--qa --qa-toast=1 --shot-frame=26`: muestra el aviso de un modo (1 = DUELO LAN, 2 = FFA LAN).
- `--qa-click-play --shot-frame=13`: pulsa con un clic simulado el boton 1 JUGADOR del menu (abre el campo de tiro).
- `--qa-missions --shot-frame=24`: muestra el tablero de seleccion de expedientes.
- `--qa-mission=N` (0, 1 o 2) elige el expediente para las pruebas `stealth*`.
- `--qa-game=stealth*` con `--qa-mission=N`: estados de prueba de las misiones: `stealth`, `stealth_target`, `stealth_object`, `stealth_hide`, `stealth_alert`, `stealth_extract`, `stealth_end`, `stealth_live` (IA real: patrulla, detecta, alarma y dispara). Combinables con `--qa-fire` para disparar en el fotograma 14 y con `--shot-frame=N` para capturas.
- `--qa-game=duel* --shot-frame=N`: estados de prueba del duelo: `duel`, `duel_enemy`, `duel_scope`, `duel_aim` (rival apuntando con laser), `duel_hit` (con `--qa-fire` para abatir de cabeza), `duel_hunt` (rival en el suelo), `duel_end`, `duel_lose`; en vivo: `duel_live` (campanario: otea, apunta y dispara), `duel_hunt_live` (rival en el suelo), `duel_hunt_path` (rival baja del campanario y recorre el grafo de calles).
- `--qa-game=<tipo> --shot-frame=N`: abre la partida en un estado de prueba: `bots`, `near`, `scope`, `hit`, `head`, `scopehit`, `endwin`, `endlose`, `down`, `novm`, `empty`, `drag`, `move` (joystick izquierdo simulado; imprime la posicion a los fotogramas 55, 100 y 140), `cover` (jugador junto al borde de un muro: agachado y arrimado), `lookleft`, `lookright`, `lookback` (vistas a los lados y atras), `botback` (bot de espaldas), `live` (piloto automatico), `livelose` (bots que te eliminan).
- `--qa-game=hit --qa-fire --shot-frame=19`: dispara en el fotograma 14 (util con `hit`, `head`, `scopehit`).
- `--qa-game=live` (o `livelose`): prueba automatica sin ventana (con `--headless --fixed-fps 30 --quit-after N`) que juega, gana/pierde, reinicia y vuelve al menu.
- `--qa-story --shot-frame=N`: abre el tablero de la campana (modo historia).
- `--qa-characters --shot-frame=N`: abre la seleccion de personajes.
- `--qa-duelmaps --shot-frame=N`: abre la seleccion de mapas de duelo.
- `--qa-options --shot-frame=N`: abre las opciones del menu principal.
- `--qa-map=N` (0 PUEBLO, 1 PUERTO, 2 DESIERTO) con `--qa-game=duel*`: elige mapa de duelo.
- `--qa-pause` / `--qa-pause-options` con `--qa-game=<tipo>`: abre la pausa o su pestana de opciones.
- `--qa-mission=N` (0..5) con `--qa-game=story*`: misiones de la campana; `story_cut` y `story_cut_dialogue` muestran las cinematicas; `story_mission` abre la mision jugable.
- `--qa-game=duel_wall --shot-frame=20`: prueba headless de disparo contra pared (imprime el resultado del impacto).
