# Inko · Make your point.

Anota sobre el escritorio sin capturarlo. Inko vive en la barra de menú y funciona sin internet. Los dibujos se conservan en memoria hasta que caducan, se borran o cierras la app. Las preferencias son locales.

**Primera prueba** — Abre Inko y busca la gota de tinta en la barra superior. Mantén **⌥ + Espacio** y arrastra para dibujar una flecha. Al soltar vuelves a la aplicación de abajo. El grupo permanece cinco segundos y se desvanece durante 400 ms. Para una explicación larga, pulsa **⌃⌥A**. Verás la barra y los dibujos durarán hasta que los borres. Vuelve a pulsar la combinación o usa Escape para navegar.

## Instalación

Requiere macOS 14 o posterior. Abre [Inko-1.1.1.dmg](dist/Inko-1.1.1.dmg), arrastra Inko a Applications, expulsa el volumen y abre Inko desde Aplicaciones. No necesita Xcode en el equipo de destino. El DMG local tiene firma ad hoc y carece de notarización. Gatekeeper puede bloquear una copia descargada. Consulta [distribución](docs/DISTRIBUTION.md) antes de compartirla.

## Controles predeterminados

| Contexto | Teclas | Acción |
|---|---|---|
| Global | ⌥ + Espacio sostenido | Dibujar temporalmente |
| Global | ⌃⌥A | Alternar dibujo y navegación |
| Global | ⌃⌥S | Activar o quitar Spotlight |
| Dibujo persistente | Espacio sostenido | Interactuar con la aplicación inferior |
| Dibujo | V · P · L · A | Selección, lápiz, línea, flecha |
| Dibujo | C | Flecha curva a mano alzada |
| Dibujo | R · O · T | Rectángulo, elipse, texto |
| Dibujo | H · K · E | Resaltador, láser, borrador |
| Dibujo | ⇧ al arrastrar | Ángulos de 45°, círculos o cuadrados |
| Dibujo | ⌘Z · ⇧⌘Z | Deshacer o rehacer |
| Selección | ⌘D · ⌫ | Duplicar o eliminar |
| Dibujo | ⌘⌫ · Tab · Esc | Borrar todo, alternar barra o cancelar y navegar |
| Texto | ↩ · ⌘↩ · Esc | Nueva línea, confirmar o cancelar la edición |

Para personalizar el dibujo temporal, abre **Configuración → Atajos → Mantener**, pulsa la combinación actual y presiona la nueva. Usa **Usar ⌥Espacio** para recuperar solo este atajo. Los atajos guardados se conservan al actualizar.

Durante la activación temporal, las teclas de herramienta llevan los modificadores de la activación. Los atajos globales tienen prioridad si coinciden. Para elegir una herramienta antes de una presentación, usa el modo persistente. Inko recuerda la última herramienta rápida compatible. Texto, selección y borrador no sustituyen esa memoria rápida.

- **Flecha curva** — Pulsa C y dibuja como con el lápiz. La punta sigue el tramo final. La opción de doble punta también añade una al comienzo. Para reutilizarla con ⌥ + Espacio, deja activado «Recordar última herramienta».
- **Seleccionar** — Pulsa sobre el trazo y arrastra. El punto azul cambia el tamaño. Abre el círculo de color para aplicar propiedades a la selección.
- **Texto** — Pulsa con T, escribe y confirma. Para editar, vuelve a pulsar sobre el texto con T. Si comienzas a escribir durante una activación breve, la edición continúa en modo persistente.
- **Presentar** — Arrastra el asa de seis puntos de la barra. En el menú de la gota puedes ocultar dibujos, cambiar de pizarra o volver a transparente. La tinta permanece anclada a la pantalla aunque desplaces el documento. Al salir del dibujo se retira la pizarra.
- **Configurar** — En General puedes cambiar el aspecto, orientación, memoria de herramientas e inicio de sesión. En Activación elige la barra, el desvanecimiento y la herramienta por modo. Desactiva la memoria para usar siempre los valores del perfil. Los cambios de duración afectan a dibujos nuevos. Herramientas permite editar los seis colores favoritos. Cursor controla los efectos opcionales. En Atajos pulsa una combinación y presiona la nueva.

## Desarrollo local

Se necesita Xcode con el SDK de macOS y las herramientas de Apple operativas. No hay paquetes externos. Desde la raíz ejecuta el script correspondiente.

```sh
./Scripts/build.sh
./Scripts/run.sh
./Scripts/test.sh
./Scripts/package.sh
./Scripts/verify-install.sh
./Scripts/clean.sh
```

Cierra Inko antes de las pruebas para liberar los atajos. La limpieza conserva dist. Ver [desarrollo y pruebas](docs/DEVELOPMENT.md), [arquitectura](docs/ARCHITECTURE.md) e [historial](CHANGELOG.md).

## Problemas frecuentes

- **Si la gota queda oculta** — Pulsa ⌃⌥A, muestra la barra con Tab si hace falta y abre el engranaje. En General está «Salir de Inko».
- **No aparece ninguna ventana** — Es el inicio normal. Abre la gota en la barra de menú. Si falta espacio en la barra, prueba en un escritorio con menos menús visibles.
- **No responde un atajo** — Comprueba en el menú si hay un conflicto, cierra otras copias de Inko y cambia la combinación en Configuración. Los códigos son físicos y algunos símbolos pueden diferir según la distribución del teclado.
- **El mouse dibuja cuando quieres navegar** — Usa Esc, ⌃⌥A o Navegar en el menú. Dentro del editor, Esc cancela primero la escritura.
- **La audiencia no ve los trazos** — El overlay es otra ventana. Comparte la pantalla completa y verifica la vista del receptor. Una ventana compartida por separado puede excluir la tinta.
- **Desinstalar** — Si quieres borrar el estado de Inko, usa General → Restablecer datos y preferencias. Sal desde la gota y elimina Inko.app de Aplicaciones. Consulta los [posibles residuos locales](docs/DISTRIBUTION.md).
