# Desarrollo y verificación

## Entorno y flujo

Se usó macOS 26.6.2 arm64, Xcode 27.3 (27C47), Swift 6.4.4 en modo de lenguaje Swift 5 y SDK 27.3. El proyecto usa grupos sincronizados de Xcode. Se requiere una instalación completa de Xcode compatible con ese formato y el SDK. Los scripts comprueban las herramientas y no instalan componentes.

1. Modifica Sources y añade pruebas en Tests. La versión y el despliegue mínimo se definen en Inko.xcconfig.
2. Ejecuta ./Scripts/build.sh para Debug o ./Scripts/build.sh Release para las dos arquitecturas. ./Scripts/run.sh abre la compilación Debug. Evita tener dos instancias con los mismos atajos.
3. Cierra Inko y ejecuta ./Scripts/test.sh con una sesión de escritorio disponible. Se compila el paquete XCTest local con los frameworks del Xcode activo. Después la app Debug ejecuta --verify con preferencias predeterminadas sin guardar cambios. Las pruebas muestran paneles brevemente.
4. Comprueba .build/tests.log, .build/Toolbar.png y .build/Settings.png. Las imágenes se obtienen exclusivamente de las vistas de Inko en Debug. La prueba se ejecuta desde el script, no desde un destino de pruebas de Xcode.
5. Ejecuta ./Scripts/package.sh y ./Scripts/verify-install.sh. ./Scripts/clean.sh borra solo .build y .cache tras comprobar raíz, marcadores del proyecto y enlaces simbólicos. Para retirar distribuciones elimina los archivos de dist que hayas generado.

Para regenerar el icono desde la raíz se puede ejecutar lo siguiente en Bash.

```bash
source Scripts/env.sh
prepare
mkdir -p .build/Inko.iconset
xcrun swift Scripts/Icon.swift .build/Inko.iconset
iconutil -c icns .build/Inko.iconset -o Sources/Resources/Inko.icns
```

## Añadir una herramienta

Añade el caso y símbolo en Tool, el comando y la tecla en Bindings.swift con el mismo título para la asociación de la barra. Implementa geometría y prueba de impacto en Mark. Procesa gestos en Canvas, agrupados con begin y finish. Si la herramienta es transitoria evita generar historial. Comprueba Shift, cancelación, liberación parcial, memoria de herramienta, selección, caducidad y ambos perfiles. Si cambia el formato persistido conserva compatibilidad con los valores previos o añade una migración. Actualmente los datos no decodificables vuelven a valores de fábrica.

## Registro del 22 de diciembre de 2026

**Automatizado.** Ocho pruebas XCTest aprobadas. Cubren geometría, impacto, restricción angular, flecha, persistencia en una suite temporal, agrupación, transformación, límite de historial, cancelación y expiración con tiempo controlado. La prueba Debug también pasó con eventos Carbon enviados al destino de la propia aplicación y eventos de mouse enviados al panel. Validó la aplicación frontal durante el dibujo, repetición, dos flechas, liberación durante arrastre, navegación con Espacio, Escape, edición y reedición de texto con acentos, movimiento, duplicación, borrado, conflicto de atajos, cambio de orientación, conversión de coordenadas, pizarra y Spotlight. También se ejecutaron las pruebas y limpieza sobre una copia en una ruta con espacios.

**Distribución.** Compilación Release sin advertencias de compilador observadas. Se verificaron firma, bibliotecas, arquitecturas, mínimo declarado, checksum, montaje, enlace a Applications, extracción y ejecución en una ubicación temporal independiente con la imagen expulsada. lsof no mostró recursos del repositorio abiertos por la copia al tomar la muestra, excluyendo los descriptores estándar. En reposo, ps informó 0,0 % de CPU y RSS de 47 216, 47 216 y 44 688 KiB a los 2, 5 y 10 segundos. Son muestras breves en Apple Silicon. No miden latencia, consumo durante dibujo ni fugas a largo plazo.

**Inspección visual y límites.** Se revisaron el icono y las vistas renderizadas de la barra y General. El intento de enviar ⌃⌥D mediante automatización dirigida a TextEdit dejó un carácter de control en el documento de prueba. No acredita la ruta de teclado físico del sistema. Se descartó el documento. El proceso de pruebas no disponía de autorización para publicar eventos globales. No se modificaron permisos.

## Matriz manual pendiente

| Caso | Procedimiento y criterio de aceptación |
|---|---|
| A · Editor | En VS Code escribe, mantén ⌥ + Espacio, arrastra, suelta y escribe enseguida. Verifica que el cursor de texto no cambie, que no se inserten caracteres extra y que la flecha dure 5 s más 400 ms. |
| B · Grupo | Dibuja tres trazos, espera más de 5 s sin soltar y verifica que desaparezcan juntos solo después de soltar. Repite soltando primero un modificador. |
| C · Navegador | En modo persistente dibuja, navega, pulsa un enlace y desplázate. La tinta debe mantenerse en el mismo punto. Vuelve a dibujar. |
| D · Texto | Escribe varias líneas con acentos, confirma, vuelve a editar, prueba composición de caracteres, mueve y navega. Comprueba la recuperación del foco real. |
| E · Recuperación | Pulsa Escape durante arrastre y comprueba que se puede interactuar de inmediato. Repite tras cambiar de Space, suspender y reanudar. |
| F · Instalación | La copia local independiente pasó. Falta instalar desde Finder en otra Mac tras transferencia, reiniciar y comprobar Gatekeeper. |

También quedan pendientes pruebas físicas en macOS 14 e Intel, varias pantallas y escalas Retina, desconexión de monitores, Stage Manager, pantalla completa, VoiceOver, teclado no estadounidense, inicio con macOS, red desconectada y una jornada prolongada. En videollamada comprueba desde otro dispositivo tanto compartir pantalla completa como compartir una ventana. La segunda modalidad puede excluir el panel de Inko.

## Verificación de 1.1.0

Pasaron diez pruebas XCTest y la integración Debug con las combinaciones predeterminadas registradas. Se comprobaron curvas con extremos repetidos, trazos cortos y cerrados, dirección en ambos extremos, impacto, redimensionamiento, selección por comando, recuerdo en activación temporal y liberación a medio arrastre. Se inspeccionó la barra renderizada. La integración entrega eventos al proceso de prueba y al panel. La prueba con teclado físico sigue pendiente.

## Verificación de 1.1.1

Pasaron las diez pruebas XCTest y la integración Debug. Se comprobó el registro de ⌥ + Espacio, su reasignación a ⌃⌥D, el rechazo de conflictos, la recuperación del valor predeterminado y la persistencia de combinaciones en una suite temporal. La comprobación de escritura en un editor con teclado físico sigue pendiente.
