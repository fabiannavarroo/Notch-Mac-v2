# NotchMac

Convierte el notch del Mac en el centro de lo que pasa en tu ordenador: música, actividades en directo, bandeja de archivos, estadísticas del sistema, consumo de IA, calendario, temporizadores y mucho más.

NotchMac 2 está construido sobre el código de [Atoll](https://github.com/Ebullioscopic/Atoll) (GPL-3.0), que a su vez deriva de [boring.notch](https://github.com/TheBoredTeam/boring.notch) (GPL-3.0). Ver [Atribución](#atribución).

## Instalación

1. Descarga el `.dmg` de la [última release](https://github.com/fabiannavarroo/Notch-Mac-v2/releases/latest) y ábrelo.
2. Arrastra **NotchMac** a la carpeta **Aplicaciones**.
3. **Primera apertura:** la app no está notarizada por Apple, así que macOS la bloquea la primera vez. Ábrela una vez, cierra el aviso y ve a **Ajustes del Sistema → Privacidad y seguridad → Abrir igualmente** (desde macOS 15 ya no vale «clic derecho → Abrir»). También puedes ejecutar:

   ```bash
   xattr -dr com.apple.quarantine /Applications/NotchMac.app
   ```

4. Concede **Accesibilidad** cuando NotchMac lo pida (hace falta para que las teclas de volumen y brillo muestren solo el HUD de NotchMac).

A partir de ahí NotchMac se actualiza sola con Sparkle (se puede desactivar en Ajustes → Acerca de). Desde la 2.0.2 la app va firmada siempre con el mismo certificado, así que los permisos se mantienen entre actualizaciones.

A partir de ahí NotchMac se actualiza sola con Sparkle (se puede desactivar en Ajustes → Acerca de).

**Requisitos:** macOS 14.6 Sonoma o posterior, Apple Silicon o Intel. Algunas funciones (resumen de PDF con Apple Intelligence, Liquid Glass) necesitan macOS 26.

## Funciones

- **Notch cerrado** con portada y ecualizador de lo que suena, y actividades en directo: carga, descargas, concentración, grabación de pantalla, temporizadores, AirPods y Bluetooth.
- **Reproductor** con Apple Music, Spotify, YouTube Music, TIDAL, Cider y cualquier app vía Now Playing; letra sincronizada, paralaje de la portada y gestos del trackpad para saltar o avanzar.
- **Bandeja de archivos** con miniaturas, extensión y tamaño, selección múltiple, Vista rápida, AirDrop/LocalSend y arrastrar fuera a otras apps.
- **Zona de acciones al arrastrar:** al soltar un archivo sobre el notch eliges guardarlo en la bandeja, enviarlo por AirDrop, resumirlo con Apple Intelligence (PDF), copiar su ruta o abrir la Vista rápida.
- **Estadísticas del sistema:** CPU, GPU, memoria, red, disco y batería, con gráficas en directo y procesos que más consumen. Solo se miden con la pestaña abierta.
- **Consumo de IA:** Claude Code, Codex (ChatGPT) y GitHub Copilot, entre otros, con tokens, porcentaje de uso, límites, tiempo hasta el reinicio y avisos al acercarte al límite. Usa las sesiones que ya tienes iniciadas (no hace falta clave API para estos tres); si un proveedor no da un dato, se indica como no disponible.
- **Pantalla de bloqueo:** reproductor, temporizador, tiempo, batería y recordatorios.
- **HUD propios** de volumen, brillo y teclado, modo minimalista, portapapeles con historial, selector de color, notas, calendario y recordatorios, mantener despierto…
- **Ajustes** con el estilo de Ajustes del Sistema: tamaño del notch, animaciones y su velocidad, comportamiento al pasar el cursor, pestaña por defecto, widgets visibles, estadísticas, proveedores de IA, modo minimalista, inicio de sesión, actualizaciones y arrastrar y soltar.

## Compilar

Requisitos: Xcode 16 o posterior.

```bash
git clone https://github.com/fabiannavarroo/Notch-Mac-v2.git
cd Notch-Mac-v2
open NotchMac.xcodeproj
```

Esquema **NotchMac** → Run (⌘R). Desde la terminal:

- `scripts/build-app.sh`: compila Debug, firma ad-hoc y abre la app (`--no-open` para no abrirla).
- `scripts/make-dmg.sh`: compila Release y genera `build/NotchMac-<versión>.dmg` con la ventana de instalación.
- `scripts/generate-icons.sh`: regenera todos los iconos desde los SVG de `branding/`.

## Publicar una versión

Crea y sube un tag `vX.Y.Z`. El workflow [`release-fork.yml`](.github/workflows/release-fork.yml) compila, firma el `.zip` para Sparkle, crea la release con el `.dmg` y el `.zip`, y actualiza [`updater/appcast.xml`](updater/appcast.xml). Detalles en [docs/RELEASE.md](docs/RELEASE.md).

## Estructura

- `NotchMac/` — código de la app (SwiftUI + AppKit).
- `NotchMac.xcodeproj` — proyecto de Xcode.
- `branding/` — logo e iconos en vectorial.
- `Configuration/dmg/` — fondo y ajustes del instalador.
- `updater/` — appcast de Sparkle.
- `mediaremote-adapter/`, `Frameworks/` — adaptador de MediaRemote para macOS 15+.

## Atribución

NotchMac es software libre bajo la **GNU GPL v3.0** ([LICENSE](./LICENSE)).

- Basado en **Atoll** (© 2024-2026 Atoll Contributors, GPL-3.0). Las cabeceras de cada archivo y [NOTICE](./NOTICE) conservan su atribución. NotchMac no usa el nombre, el logo ni los recursos gráficos propios de Atoll y no está afiliado a ese proyecto.
- Atoll deriva de **boring.notch** de TheBoredTeam (GPL-3.0).
- Otros componentes de terceros: [THIRD_PARTY_LICENSES](./THIRD_PARTY_LICENSES).
