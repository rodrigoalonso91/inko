# Distribución y aislamiento

## Compilación personal

Ejecuta ./Scripts/package.sh en la raíz. Obtiene CFBundleShortVersionString de la app Release, valida la firma, exige arm64 y x86_64 y comprueba con otool que las dependencias directas procedan de /System/Library o /usr/lib. Genera una imagen comprimida HFS+ con Inko.app, un enlace a /Applications, el icono y una guía de arrastre. La disposición final de los iconos depende de Finder. hdiutil verifica y monta la imagen en solo lectura. El script comprueba el enlace y la firma, copia la aplicación a dist y expulsa el volumen.

El resultado es dist/Inko.app y dist/Inko-1.1.1.dmg. La firma ad hoc con Hardened Runtime permite comprobar la integridad local sin una membresía de pago. No autentica al autor ante Apple. La versión mínima declarada es macOS 14.0 en ambas arquitecturas. Se ejecutó en Apple Silicon con macOS 26.6.2. No se comprobó la ejecución en Intel ni en todas las versiones intermedias.

./Scripts/verify-install.sh vuelve a montar la imagen, extrae la app a una carpeta única en /private/tmp, expulsa el DMG y ejecuta el binario desde la copia. Comprueba la actividad del proceso y los archivos abiertos. Al terminar detiene solo ese proceso y retira la copia temporal. No instala nada en Aplicaciones.

## Instalar y desinstalar

Envía solamente el DMG a la otra Mac. El destinatario abre la imagen, arrastra Inko a Applications, expulsa el volumen y abre Inko desde Aplicaciones. La app incluye su icono y usa las bibliotecas del sistema. Puede eliminarse el DMG y el proyecto de desarrollo.

Gatekeeper puede impedir abrir una copia recibida por internet. Confirma primero su procedencia e integridad. Sigue las [instrucciones de Apple sobre apertura segura](https://support.apple.com/es-es/102445) si confías en esa copia. No desactives Gatekeeper ni retires atributos de cuarentena de forma global. Si el sistema detecta software malicioso o una firma dañada, no continúes.

Para desinstalar, desactiva el inicio opcional si lo activaste, sal desde el menú de la gota y elimina Inko.app. General → Restablecer datos y preferencias elimina los dibujos e historial en memoria, repone los valores iniciales y solicita retirar el inicio de sesión si estaba registrado. Puede quedar un archivo de preferencias con los valores de fábrica.

## Firma verificada opcional

Requiere una identidad Developer ID Application válida instalada en el llavero y un perfil de notarytool configurado por el propietario. No copies certificados, claves o contraseñas al proyecto. La firma con sello de tiempo necesita conectividad. Esta modalidad no se ejecutó.

```sh
INKO_SIGN_ID="Developer ID Application: NOMBRE (TEAMID)" ./Scripts/package.sh
codesign --verify --deep --strict --verbose=2 dist/Inko.app
codesign --display --verbose=4 dist/Inko.app
codesign --verify --verbose=2 dist/Inko-1.1.1.dmg
```

Comprueba la identidad, la marca runtime y el sello de tiempo. Solo con autorización expresa para enviar el DMG a Apple, sigue el [flujo oficial de notarización](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution). Sustituye el nombre del perfil y el archivo si cambió la versión.

```sh
image="dist/Inko-1.1.1.dmg"
xcrun notarytool submit "$image" --keychain-profile "PERFIL" --wait
```

Continúa únicamente si el estado devuelto es Accepted. Adjunta el ticket al mismo DMG enviado. No lo reconstruyas después.

```sh
xcrun stapler staple "$image"
xcrun stapler validate "$image"
spctl --assess --type open --context context:primary-signature --verbose=4 "$image"
./Scripts/verify-install.sh
```

El ticket se adjunta a la imagen. Si se distribuye la app por separado, hay que preparar y verificar ese formato de distribución por su cuenta.

## Qué queda fuera del repositorio

| Categoría | Ubicación y alcance |
|---|---|
| Proyecto | Cero dependencias de terceros. Código, icono, proyecto Xcode y scripts en la raíz. DerivedData, temporales, módulos, registros y productos se dirigen a .build, .cache y dist desde los scripts. |
| Herramientas compartidas | Xcode, SDK, Swift, frameworks, hdiutil, iconutil, codesign y demás herramientas de Apple ya instaladas. No se cambiaron ni se instalaron paquetes. |
| Sistema y herramientas | Xcode, Swift y macOS pueden gestionar índices, cachés, preferencias del IDE, diagnósticos, logs unificados, LaunchServices y temporales en ~/Library, /private/var/folders u otras ubicaciones del sistema. Abrir el proyecto directamente en Xcode puede usar su DerivedData predeterminada. La prueba independiente utiliza brevemente /private/tmp/Inko-Test.*. La prueba de preferencias crea y descarta un dominio con UUID. |
| Uso de Inko | UserDefaults usa el dominio com.rodrigoalonso.inko, normalmente ~/Library/Preferences/com.rodrigoalonso.inko.plist. AppKit puede conservar estado de ventanas, cachés o preferencias de paneles del sistema. SMAppService solo registra el inicio a petición explícita. |

No se garantiza aislamiento absoluto de los procesos del sistema. No borres cachés compartidas. La limpieza local conserva los artefactos de dist y los archivos personales de Xcode. No se guardan capturas ni dibujos de sesiones en disco.
