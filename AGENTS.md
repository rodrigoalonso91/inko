# Inko

Aplicación personal de barra de menú para anotar sin interrumpir el trabajo. macOS 14+, Swift, AppKit, Core Graphics, SwiftUI y XCTest. Interfaz y documentación en español, identificadores y comentarios técnicos en inglés. Consultar Context7 para APIs (resolve-library-id y luego query-docs por tema) y comprobar el SDK local. Preferir modelos por valor, un coordinador principal, un panel no activante por pantalla y estado de sesión separado del renderizado.

No instalar paquetes ni cambiar el sistema, perfiles, PATH, configuración de Xcode o cachés globales. Cero dependencias externas. No usar sudo, APIs privadas, captura de pantalla, telemetría o registro de teclas. Sin commits, publicación, servicios externos, credenciales o notarización sin autorización. Conservar el trabajo existente.

Usar ./Scripts/build.sh, run.sh, test.sh, package.sh y clean.sh desde Scripts. Mantener derivados, temporales y cachés configurables en .build y .cache, distribución en dist. Verificar firma, arquitecturas, bibliotecas e instalación independiente desde DMG. La firma local ad hoc no acredita identidad.

Validar por etapas. Primero mantener ⌥ + Espacio sobre un editor, dibujar varios trazos sin tomar foco, finalizar incluso a mitad de arrastre al soltar y volver inmediatamente a navegación. Ningún trazo del grupo caduca antes de soltar. Después esperar 5 s y bajar opacidad durante 400 ms. ⌃⌥A alterna dibujo persistente sin caducidad por defecto. Escape cancela y libera interacción. Comprobar texto acentuado, navegación en navegador, monitores, pantalla completa y compartir escritorio. Probar con tiempo inyectado, distinguir pruebas reales de pendientes en docs/DEVELOPMENT.md.

## Continuidad

- Lee README.md, docs/ARCHITECTURE.md y la matriz pendiente en docs/DEVELOPMENT.md. La numeración 1.0.0 identifica la entrega local. No equivale a certificación ni a una prueba física de las teclas.
- Controller en Sources/App/main.swift coordina paneles, preferencias y ciclos de vida. Mantén los modelos y el reloj inyectado en Sources/Drawing. Sources/Overlay procesa gestos y efectos. Sources/Shortcuts usa Carbon para acciones concretas y Sources/UI aloja las vistas. El proyecto Xcode sincroniza Sources.
- Los comandos ejecutables desde la raíz son ./Scripts/build.sh, ./Scripts/run.sh, ./Scripts/test.sh, ./Scripts/package.sh, ./Scripts/verify-install.sh y ./Scripts/clean.sh. Cierra antes cualquier copia de prueba propia. No cierres procesos ajenos. La verificación de instalación usa una copia temporal única fuera de la raíz, la retira y conserva el proyecto.
- Mantén la compatibilidad de UserDefaults. No reinicies vencimientos de grupos anteriores. Evita timers por marca y elimina elementos vencidos del historial. Desregistra acciones contextuales durante la edición y al volver a navegación. Conserva la salida desde el menú.
- Usa Inko.xcconfig como fuente de versión. Sigue docs/DISTRIBUTION.md. Verifica las dos arquitecturas y el mínimo de despliegue, separa ejecución real de inspección estática e informa cualquier prueba no ejecutada. Cualquier cambio de herramientas compartidas, firma con credenciales o envío externo requiere autorización.
