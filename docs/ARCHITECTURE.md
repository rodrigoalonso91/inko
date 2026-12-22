# Arquitectura

La app es un único proceso LSUIElement. No requiere un servicio de fondo. El trabajo de AppKit, las acciones y la presentación se serializan en el hilo principal.

## Responsabilidades

- **App/main.swift** crea el elemento de estado, los paneles y los atajos. Controller posee Session y las preferencias observables. refresh decide interacción, visibilidad, repintado y próxima actualización.
- **Shortcuts** envuelve RegisterEventHotKey y el manejador de eventos de pulsación y liberación. Los únicos registros permanentes son Mantener, Alternar y Spotlight. El conjunto de teclas pulsadas contiene identificadores de acciones de Inko. Se descartan repeticiones. RecorderButton recibe una combinación en la ventana de configuración y prueba su registro antes de persistirla.
- **Overlay** crea un NSPanel sin bordes y no activante por NSScreen. Usa canJoinAllSpaces y fullScreenAuxiliary. El identificador de pantalla separa las anotaciones. Los eventos llegan en puntos locales con origen inferior izquierdo. Los efectos convierten la ubicación global a puntos del panel. AppKit gestiona la densidad Retina. Al cambiar pantallas se termina la sesión de dibujo, se reconstruyen los paneles y se valida la barra contra los marcos visibles. El contenido de una pantalla desconectada sigue en memoria mientras tenga vigencia.
- **Drawing** mantiene marcas de valor con UUID, herramienta, puntos, estilo, fecha, pantalla, texto y perfil temporal. NSBezierPath y Core Graphics trazan segmentos, curvas suavizadas, figuras y flechas. Las pruebas de impacto ensanchan el contorno para facilitar la selección. La edición se aplica a la marca original por identificador.
- **Settings y UI** guardan un objeto Codable en UserDefaults. Las vistas SwiftUI se alojan en ventanas de AppKit. El asa mueve el panel mediante performDrag. La preferencia de inicio usa SMAppService.mainApp y depende del estado del sistema.

## Estados y foco

| Estado | Eventos | Salida |
|---|---|---|
| Inactivo | Paneles ocultos. Solo atajos globales y menú | Mostrar tinta o activar dibujo |
| Dibujo temporal | Varios gestos por pulsación. El panel evita tomar foco | Soltar confirma el trazo abierto. Escape lo descarta |
| Dibujo persistente | Herramientas y barra configurables. Espacio suspende la captura del mouse | Alternar o Escape |
| Edición | Un panel puede ser clave. NSTextView gestiona selección de texto, acentos y composición | ⌘↩ confirma. Esc cancela. Vuelve a dibujo persistente |
| Navegación | Paneles visibles si hace falta, con ignoresMouseEvents | Nuevo atajo, ocultar o salir |

El dibujo normal mantiene la aplicación frontal. Para texto se recuerda la aplicación previa, se permite el foco al editor y se retiran los atajos contextuales. Al terminar se intenta devolver el foco si Inko sigue activo. La edición iniciada desde Mantener cierra primero el grupo temporal. Al suspender se cancelan operaciones pendientes. Durante Mantener un temporizador de respaldo cada 180 ms revisa únicamente los modificadores y, si está disponible desde la pulsación inicial, el estado físico de la tecla asignada. Se invalida al terminar. La vía normal de salida es el evento de liberación.

## Historial y tiempo

Una transacción conserva el estado previo desde mouseDown hasta mouseUp. El borrado por arrastre también constituye una operación. Se guardan hasta 60 estados anteriores con arrays de Swift que comparten almacenamiento hasta una modificación. Editar tras deshacer descarta la rama de rehacer. El límite cuenta operaciones, no bytes. Trazos muy largos aún pueden consumir memoria apreciable.

La sesión recibe tiempo monotónico en segundos. Un inicio ausente indica un trazo temporal en curso. Al soltar se asigna el mismo instante a todas las marcas pendientes, incluidas las del historial. El modo persistente fija el inicio al confirmar. La opacidad es lineal durante la duración elegida. Mientras existe selección se muestra la marca a opacidad completa respecto de su estilo. Al deseleccionar se respeta el vencimiento original. Al editar texto la marca pasa al editor y, al confirmar, se renueva su tiempo.

Un solo temporizador de presentación se programa para el próximo vencimiento. Solo durante una animación solicita actualizaciones a intervalos de aproximadamente 1/60 s. Se eliminan las marcas caducadas de la escena y el historial, incluidas las que solo existen en Rehacer. Los efectos opcionales usan monitores locales y globales exclusivos de mouse, que se retiran al ocultar o desactivar. El láser conserva una estela breve.

## Referencias funcionales

Se revisaron el acceso por menú de [Presentify](https://presentifyapp.com/faq), las dos formas de activación de [DemoPro](https://demoproapp.com/faq.html), la navegación entre trazos de [ScreenBrush](https://screenbrush.macupdate.com/) y el dibujo sobre otras aplicaciones de [Epic Pen](https://epicpen.com/). El icono, los controles y el código se crearon para Inko.
