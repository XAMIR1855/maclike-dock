# Mac-like Dock for KDE Plasma

A macOS-style dock widget for **KDE Plasma 6**: icons magnify as the mouse glides over them, you drag apps to reorder them, and you drag them out to remove them.

![Magnification](screenshots/magnify.gif)

*[Leer en español](#español)*

## Features

- **Magnification:** icons grow smoothly around the cursor and the bar stretches with them. The app name appears above the icon.
- **Drag to reorder:** grab an icon and move it. The other icons slide out of the way and the new order is saved.
- **Drag out to remove:** pull a pinned icon up and out of the dock and release it ("Remove from Dock").
- **Drop to add:** drag an app from the desktop, Dolphin or the application menu onto the dock. It lands where you drop it.
- **Grows like the macOS Dock:** icons keep their size as you add apps. They only shrink when the dock would no longer fit on the screen.
- **Rounded icons:** square app icons get macOS-style rounded corners so they match the rest.
- **Running indicators:** a dot under open apps, a wider bar under the active one.
- **Clicks:** left click opens or focuses the app (minimizes it if it is already active, cycles through its windows if it has several). Middle click opens a new window. Right click shows a menu: new window, keep in or remove from the dock, close.
- **Start button:** the KDE icon on the left opens your application launcher.
- English and Spanish, following the system language.

| At rest | Magnified |
|---|---|
| ![At rest](screenshots/rest.png) | ![Magnified](screenshots/zoom.png) |

| Drag to reorder | Drag out to remove |
|---|---|
| ![Reorder](screenshots/reorder.png) | ![Remove](screenshots/remove.png) |

## Requirements

- **KDE Plasma 6.0 or newer.** It does not work on Plasma 5.
- **Qt 6.5 or newer** (ships with every Plasma 6 release).
- The `plasma5support` QML module. It is installed with Plasma 6 on most distros; if the widget fails to load, install the package named `plasma5support` (Arch, Fedora, openSUSE) or `libplasma5support` / `qml6-module-org-kde-plasma-plasma5support` (Debian, Ubuntu).

Any distro with Plasma 6 should work: Arch, CachyOS, EndeavourOS, Manjaro, Fedora 40+, openSUSE Tumbleweed, KDE neon, Kubuntu 25.04+, Debian 13 and others.

**Tested on:** CachyOS, Plasma 6.8.4, Qt 6.12, Wayland, one monitor. X11 and multi-monitor setups have not been tested yet. Reports are welcome in the issues.

## Install

```bash
git clone https://github.com/XAMIR1855/maclike-dock.git
cd maclike-dock
./install.sh
```

Or without the script:

```bash
kpackagetool6 --type Plasma/Applet --install package
```

## Set up the dock

The dock is a widget, so it lives inside a Plasma panel. For the macOS look, give it a panel of its own:

1. Right-click the desktop > **Add Panel** > **Empty Panel**, and move it to the bottom edge.
2. In the panel settings (**Edit Mode** > click the panel):
   - **Width:** *Fit content*
   - **Floating:** on
   - **Height:** about 68 px (the icons scale with the panel height)
3. Right-click the panel > **Add or Manage Widgets** > search for **Mac-like Dock** and add it.
4. **Make the panel background transparent.** The dock draws its own rounded background, so the panel's should be invisible. Plasma has no built-in "fully transparent" option, so install the **[Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer)** widget (also in *Get New Widgets*), add it to the same panel, and set the panel background to fully transparent (for example with the *Translucent* preset and the background opacity at 0).

To keep an app in the dock: open it, right-click its icon > **Keep in Dock**, or drag its icon from the desktop or the application menu onto the dock.

## Update

```bash
cd maclike-dock
git pull
./install.sh
systemctl --user restart plasma-plasmashell
```

## Uninstall

Remove the widget from the panel, then:

```bash
./uninstall.sh
```

## Notes

- The magnified icons are drawn in a transparent overlay window above the panel, so they can grow past the panel's edge. That window lets all clicks through to the panel.
- When Panel Colorizer hides the panel background, Plasma sometimes does not update the area of the panel that receives the mouse after the panel grows, and most of the dock stops responding. The dock works around it by widening the panel by 1 px and back whenever its size changes, which makes Plasma recalculate that area.
- The start button opens the launcher through `qdbus6`, `qdbus-qt6` or `qdbus`, whichever your distro has. You need an Application Launcher (Kickoff) widget on some panel for it to open.

## License

[MIT](LICENSE)

---

## Español

Un widget de dock estilo macOS para **KDE Plasma 6**: los iconos se agrandan al pasar el mouse, puedes arrastrar las apps para reordenarlas y sacarlas del dock arrastrándolas hacia arriba.

### Funciones

- **Zoom** suave alrededor del cursor, con el nombre de la app encima del icono.
- **Arrastrar para reordenar:** los demás iconos se apartan y el orden se guarda.
- **Arrastrar fuera para quitar:** saca un icono anclado hacia arriba y suéltalo ("Quitar del Dock").
- **Soltar para añadir:** arrastra una app desde el escritorio, Dolphin o el menú de aplicaciones y queda donde la sueltes.
- **Crece como el Dock de macOS:** los iconos mantienen su tamaño y solo se achican cuando ya no caben en la pantalla.
- **Iconos redondeados:** los iconos cuadrados reciben esquinas redondeadas estilo macOS.
- **Indicadores:** un punto bajo las apps abiertas y una barra más ancha bajo la activa.
- **Clic izquierdo** abre o enfoca la app, **clic central** abre una ventana nueva, **clic derecho** muestra el menú.

### Requisitos

- **KDE Plasma 6.0 o superior** (no funciona en Plasma 5) y **Qt 6.5 o superior**.
- El módulo QML `plasma5support`, que viene con Plasma 6 en casi todas las distros. Si el widget no carga, instala el paquete `plasma5support` (Arch, Fedora, openSUSE) o `libplasma5support` / `qml6-module-org-kde-plasma-plasma5support` (Debian, Ubuntu).

Debería funcionar en cualquier distro con Plasma 6: Arch, CachyOS, EndeavourOS, Manjaro, Fedora 40+, openSUSE Tumbleweed, KDE neon, Kubuntu 25.04+, Debian 13, etc.

**Probado en:** CachyOS, Plasma 6.8.4, Qt 6.12, Wayland, un monitor. X11 y varios monitores aún no están probados.

### Instalación

```bash
git clone https://github.com/XAMIR1855/maclike-dock.git
cd maclike-dock
./install.sh
```

### Configurar el dock

1. Clic derecho en el escritorio > **Añadir panel** > **Panel vacío**, y llévalo al borde inferior.
2. En la configuración del panel: **Anchura:** *Ajustar al contenido*, **Flotante:** activado, **Altura:** unos 68 px.
3. Clic derecho en el panel > **Añadir o gestionar widgets** > busca **Dock estilo Mac** (o *Mac-like Dock*) y añádelo.
4. **Haz transparente el fondo del panel** con el widget **[Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer)**: añádelo al mismo panel y pon el fondo del panel totalmente transparente (por ejemplo, el preset *Translucent* con la opacidad del fondo en 0).

### Actualizar y desinstalar

```bash
git pull && ./install.sh && systemctl --user restart plasma-plasmashell   # actualizar
./uninstall.sh                                                            # desinstalar
```
