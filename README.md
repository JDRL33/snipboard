# Snipboard

Juego de sniper 3D en primera persona, con todo el mundo hecho de carton, para Android en horizontal.
Multijugador por LAN (Duelo 1v1 y FFA 4) y single player contra bots.

**Estado actual: prueba de compilacion.** El APK de prueba solo muestra una pantalla en horizontal con una caja de carton 3D girando, un boton tactil y un contador de FPS.

## Tecnologia

- Godot 4.8 (GDScript), render Compatibility (OpenGL) para maxima compatibilidad en moviles.
- Android: orientacion `sensor_landscape`, paquete `com.snipboard.game`, arm64-v8a.

## Compilacion

Cada push a `main` lanza GitHub Actions (`.github/workflows/android.yml`), que:

1. Instala Java 17 y el Android SDK.
2. Descarga Godot 4.8 y sus plantillas de exportacion.
3. Exporta el APK de debug firmado.
4. Lo sube como artifact y lo publica en la Release `test-apk`.

Descarga directa del ultimo APK de prueba:

https://github.com/JDRL33/snipboard/releases/download/test-apk/snipboard-test.apk

En el movil: abrir el enlace, permitir instalar apps de origenes desconocidos e instalar.

## Probar en local

Con Godot 4.8 abrir `project.godot` y pulsar F5. Para exportar a Android hace falta el SDK y las plantillas (lo hace el workflow).
