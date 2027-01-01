# Snipboard

Juego de sniper 3D en primera persona, con todo el mundo hecho de carton, para Android en horizontal.
Multijugador por LAN (Duelo 1v1 y FFA 4) y single player contra bots.

**Estado actual: v0.7 · jugable en el navegador (GitHub Pages).**

**Jugar en el navegador:** https://jdrl33.github.io/snipboard/ (se actualiza solo en cada push; no hace falta instalar nada). En movil, gira el telefono en horizontal; en PC se juega con raton y teclado (WASD, clic para apuntar/disparar, clic derecho o Z para la mira).

 La web y el APK abren el menu principal (diorama de carton animado con franco, diana, lata, molino, nubes y sol de papel; toca la pantalla o pulsa espacio para disparar a la diana) y el boton **JUGAR** lanza una partida FPS de francotiradores contra bots en una plaza de carton grande (32 x 28 m) con muros y coberturas para esconderse:

- Vista en primera persona con movimiento libre: **mitad izquierda** de la pantalla es un joystick virtual para moverte (o **WASD / flechas**, **Mayus** para esprintar). **Mitad derecha** apunta arrastrando; un toque rapido dispara (o boton rojo DISPARAR / espacio). **MIRA** (o clic derecho / Z) activa el visor telescopico; **R** recarga; **SALIR** vuelve al menu.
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
  - `game.gd`: logica FPS (movimiento y colision, joystick, apuntado, mira, disparo con dispersion, vida regenerable, feed de bajas, medallas, HUD y fin de ronda).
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
- `--qa --qa-toast=1 --shot-frame=26`: muestra el aviso de un modo (1 o 2).
- `--qa-click-play --shot-frame=13`: pulsa el boton JUGAR con un clic simulado y entra al modo 1 jugador.
- `--qa-game=<tipo> --shot-frame=N`: abre la partida en un estado de prueba: `bots`, `near`, `scope`, `hit`, `head`, `scopehit`, `endwin`, `endlose`, `down`, `novm`, `empty`, `drag`, `move` (joystick izquierdo simulado; imprime la posicion a los fotogramas 55, 100 y 140), `cover` (jugador junto al borde de un muro: agachado y arrimado), `lookleft`, `lookright`, `lookback` (vistas a los lados y atras), `botback` (bot de espaldas), `live` (piloto automatico), `livelose` (bots que te eliminan).
- `--qa-game=hit --qa-fire --shot-frame=19`: dispara en el fotograma 14 (util con `hit`, `head`, `scopehit`).
- `--qa-game=live` (o `livelose`): prueba automatica sin ventana (con `--headless --fixed-fps 30 --quit-after N`) que juega, gana/pierde, reinicia y vuelve al menu.
