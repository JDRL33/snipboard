# Snipboard

Juego de sniper 3D en primera persona, con todo el mundo hecho de carton, para Android en horizontal.
Multijugador por LAN (Duelo 1v1 y FFA 4) y single player contra bots.

**Estado actual: v0.2 · demo de estilo.** El APK muestra el menu principal con un diorama de carton animado (teatro de recortables en capas): franco de carton, diana, lata, molino, nubes y sol de papel. Toca la pantalla (o pulsa espacio) para disparar a la diana; los botones de modo muestran un aviso de "proximamente".

## Tecnologia

- Godot 4.8 (GDScript), render Compatibility (OpenGL) para maxima compatibilidad en moviles.
- Android: orientacion `sensor_landscape`, paquete `com.snipboard.game`, arm64-v8a.
- Todo el arte es procedural y vive en el repositorio:
  - `art.gd`: paleta, texturas de carton, materiales con contorno de tinta, recortables y modelos.
  - `diorama.gd`: escena 3D en capas, animacion ambiental y efectos de disparo.
  - `main.gd`: interfaz dibujada a medida (logotipo, panel, botones, marcador) y entrada.
  - `shaders/`: carton con contorno tipo dibujo, recortes y silueta de tinta.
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
- `--qa --qa-toast=0 --shot-frame=26`: muestra el aviso del modo 0.
