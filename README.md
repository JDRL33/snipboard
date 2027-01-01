# Snipboard

Juego de sniper 3D en primera persona, con todo el mundo hecho de carton, para Android en horizontal.
Multijugador por LAN (Duelo 1v1 y FFA 4) y single player contra bots.

**Estado actual: v0.3 · modo 1 jugador.** El APK abre el menu principal (diorama de carton animado con franco, diana, lata, molino, nubes y sol de papel; toca la pantalla o pulsa espacio para disparar a la diana) y el boton **JUGAR** lanza ya una partida real contra bots:

- Vista en primera persona desde el puesto de tiro de carton (Campo de tiro): arrastra para apuntar, toca (o boton rojo DISPARAR / espacio) para disparar; boton MIRA (o clic derecho / Z) para el visor telescopico; R recarga.
- Bots recortables que asoman tras cajas y barriles, avisan con un "!" antes de dispararte (te quitan vidas) y caen con confeti; +100 por cuerpo, +150 a la cabeza.
- Marcador de bajas / tiempo / puntos, vidas, municion, recarga automatica, dificultad creciente y panel de fin de ronda (VICTORIA o DERROTA) con estadisticas, OTRA VEZ y MENU.
- DUELO LAN y FFA LAN siguen mostrando el aviso de "proximamente".

## Tecnologia

- Godot 4.8 (GDScript), render Compatibility (OpenGL) para maxima compatibilidad en moviles.
- Android: orientacion `sensor_landscape`, paquete `com.snipboard.game`, arm64-v8a.
- Todo el arte es procedural y vive en el repositorio:
  - `art.gd`: paleta, texturas de carton, materiales con contorno de tinta, recortables y modelos.
  - `diorama.gd`: escena 3D en capas del menu, animacion ambiental y efectos de disparo.
  - `arena.gd`: escenario 3D del modo 1 jugador (pueblo, coberturas, puesto de tiro, bots y efectos).
  - `game.gd`: logica de la partida (mira, disparo, vida, puntuacion, HUD y fin de ronda).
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
- `--qa-game=<tipo> --shot-frame=N`: abre la partida en un estado de prueba: `bots`, `near`, `scope`, `hit`, `head`, `scopehit`, `endwin`, `endlose`, `down`, `novm`, `empty`, `drag`.
- `--qa-game=hit --qa-fire --shot-frame=19`: dispara en el fotograma 14 (util con `hit`, `head`, `scopehit`).
- `--qa-game=live` (o `livelose`): prueba automatica sin ventana (con `--headless --fixed-fps 30 --quit-after N`) que juega, gana/pierde, reinicia y vuelve al menu.
