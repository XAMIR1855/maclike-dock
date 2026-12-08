import QtCore
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupApplications
        sortMode: TaskManager.TasksModel.SortManual
        separateLaunchers: false
        launchInPlace: true
        // Igual que el gestor de tareas de Plasma: la lista de anclados se aplica desde el inicio (binding),
        // así las ventanas abiertas ocupan el lugar de su app anclada en vez de irse al final.
        launcherList: Plasmoid.configuration.launchers
        onLauncherListChanged: Plasmoid.configuration.launchers = launcherList
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: source => disconnectSource(source)
        function run(cmd) { connectSource(cmd) }
    }

    // Ejecuta un comando y devuelve su salida a un callback
    P5Support.DataSource {
        id: shell
        engine: "executable"
        property var pending: ({})
        onNewData: (source, data) => {
            const cb = pending[source]
            delete pending[source]
            disconnectSource(source)
            if (cb) cb(String(data["stdout"] || "").trim())
        }
        function run(cmd, cb) { pending[cmd] = cb; connectSource(cmd) }
    }

    // Textos en el idioma del sistema (español o inglés)
    readonly property bool spanish: Qt.locale().name.startsWith("es")
    function tr(en, es) { return spanish ? es : en }

    fullRepresentation: Item {
        id: dock
        // Elemento 0 = botón de inicio, luego las apps
        readonly property int count: repeater.count + 1
        readonly property real gap: 6
        readonly property real pad: 8                     // margen del fondo a los lados

        // Tamaño estilo macOS: los iconos mantienen su tamaño y la barra crece con cada app nueva.
        // Solo cuando ya no cabe en la pantalla (contando lo que ocupa el zoom) los iconos se achican.
        readonly property real maxIcon: Math.round(height * 0.78)
        readonly property real avail: Screen.width * 0.94
        readonly property real fitIcon: (avail - count * gap - pad * 2 - 4) / (count + 2.4)
        readonly property real base: Math.round(Math.max(14, Math.min(maxIcon, fitIcon)))
        readonly property real peak: Math.min(base * 1.9, 128)
        readonly property real slot: base + gap
        readonly property real range: slot * 2.6
        readonly property real restWidth: count * slot
        readonly property real restBottom: (height - base) / 2   // centrado vertical
        readonly property real debugX: -1

        // El panel tiene ancho fijo (el máximo que puede ocupar el zoom) y es transparente:
        // el fondo visible lo dibuja el propio dock, así nunca se redimensiona el panel durante el zoom.
        readonly property real maxExtra: {
            let best = 0
            for (let k = 0; k <= 2 * count; k++) {
                const m = (k / 2) * slot - restWidth / 2
                let w = 0
                for (let j = 0; j < count; j++) w += bump(Math.abs(m - ((j + 0.5) * slot - restWidth / 2)))
                best = Math.max(best, w * (peak - base))
            }
            return Math.ceil(best)
        }
        readonly property real fixedWidth: Math.min(Screen.width, restWidth + maxExtra + pad * 2 + 4)
        Layout.minimumWidth: fixedWidth + jiggle
        Layout.preferredWidth: fixedWidth + jiggle
        Layout.maximumWidth: fixedWidth + jiggle

        property real mouseRel: debugX >= 0 ? debugX - width / 2 : 0
        property real mouseY: 0
        property bool overContent: false
        property bool extDrag: false          // arrastrando una app desde fuera (escritorio, menú…)
        readonly property bool hovered: debugX >= 0 || dragging || extDrag || (mouseArea.containsMouse && overContent)
        property real zoom: hovered ? 1 : 0
        Behavior on zoom { NumberAnimation { duration: 170; easing.type: Easing.OutQuad } }
        readonly property bool zoomed: zoom > 0.001
        readonly property int hoverIndex: dragging ? dragIndex : (hovered ? indexAtRel(mouseRel) : -1)
        property var menuModel: null

        // --- Arrastrar para reordenar / sacar del dock ---
        property int pressIndex: -1
        property real pressX: 0
        property real pressY: 0
        property bool dragging: false
        property int dragIndex: -1
        property bool suppressClick: false
        readonly property bool removeArmed: dragging && mouseY < -height * 0.9 && dragIsPinned
        readonly property bool dragIsPinned: dragging && taskItem(dragIndex) ? taskItem(dragIndex).pinned : false
        property bool settling: false
        readonly property bool animateSlots: dragging || settling
        Timer { id: settleTimer; interval: 220; onTriggered: dock.settling = false }

        function bump(dist) { return dist >= range ? 0 : (1 + Math.cos(Math.PI * dist / range)) / 2 }
        function sizeAt(i) {
            const c = (i + 0.5) * slot - restWidth / 2
            return base + (peak - base) * zoom * bump(Math.abs(mouseRel - c))
        }
        function totalWidth() {
            let w = 0
            for (let j = 0; j < count; j++) w += sizeAt(j) + gap
            return w
        }
        function relX(i) {  // posición (con zoom) relativa al centro del dock
            let x = -totalWidth() / 2
            for (let j = 0; j < i; j++) x += sizeAt(j) + gap
            return x
        }
        // Posición a dibujar: el icono que se arrastra sigue al mouse, el resto va a su hueco
        function slotX(i) {
            if (dragging && i === dragIndex) {
                const w = sizeAt(i) + gap, half = totalWidth() / 2
                return Math.max(-half - w / 2, Math.min(half - w / 2, mouseRel - w / 2))
            }
            return relX(i)
        }
        function indexAtRel(rel) {
            let x = -totalWidth() / 2
            for (let j = 0; j < count; j++) {
                const w = sizeAt(j) + gap
                if (rel >= x && rel < x + w) return j
                x += w
            }
            return -1
        }
        // Hueco (índice de fila del modelo) donde insertar algo soltado en la posición rel
        function insertRowAt(rel) {
            const half = totalWidth() / 2
            if (rel < -half) return 0
            if (rel >= half) return count - 1
            const i = indexAtRel(rel)
            if (i <= 0) return 0
            const center = relX(i) + (sizeAt(i) + gap) / 2
            return rel > center ? i : i - 1
        }
        function taskItem(i) { return i > 0 ? repeater.itemAt(i - 1) : null }
        function activate(i) {
            if (i === 0) {
                // El comando qdbus se llama distinto según la distro (Arch: qdbus6, Fedora: qdbus-qt6, otras: qdbus)
                exec.run("sh -c 'for q in qdbus6 qdbus-qt6 qdbus; do command -v $q >/dev/null 2>&1 && exec $q "
                         + "org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu; done'")
                return
            }
            const item = taskItem(i)
            if (!item) return
            const m = item.model, idx = i - 1
            if (m.IsLauncher) {
                tasks.requestActivate(tasks.makeModelIndex(idx))
            } else if (m.IsGroupParent) {
                item.nextChild = (item.nextChild + 1) % m.ChildCount
                tasks.requestActivate(tasks.makeModelIndex(idx, item.nextChild))
            } else if (m.IsActive) {
                tasks.requestToggleMinimized(tasks.makeModelIndex(idx))
            } else {
                tasks.requestActivate(tasks.makeModelIndex(idx))
            }
        }

        function startDrag() {
            dragging = true
            dragIndex = pressIndex
            suppressClick = true
            overlay.place()
        }
        function updateDrag() {
            const half = totalWidth() / 2
            let target = mouseRel < -half ? 1 : (mouseRel >= half ? count - 1 : indexAtRel(mouseRel))
            target = Math.max(1, Math.min(count - 1, target))
            if (target !== dragIndex && tasks.move(dragIndex - 1, target - 1)) dragIndex = target
        }
        function endDrag() {
            if (!dragging) return
            const item = taskItem(dragIndex)
            if (removeArmed && item) {
                tasks.requestRemoveLauncher(item.model.LauncherUrlWithoutIcon)
            }
            tasks.syncLaunchers()   // guarda el nuevo orden de las apps ancladas
            dragging = false
            dragIndex = -1
            settling = true
            settleTimer.restart()
        }

        // --- Soltar apps desde fuera (escritorio, Dolphin, menú de aplicaciones) ---
        // Convierte la URL soltada en un lanzador. Si el .desktop es de una app instalada se usa
        // "applications:<archivo>", así el lanzador se une con la ventana de la app cuando se abre.
        function addDropped(url, row) {
            let s = url.toString()
            if (s.startsWith("applications:")) { addLauncherAt(s, row); return }
            let path = ""
            if (s.startsWith("desktop:/")) {
                const desk = StandardPaths.writableLocation(StandardPaths.DesktopLocation).toString()
                path = decodeURIComponent(desk.replace(/^file:\/\//, "")) + "/" + decodeURIComponent(s.substring(9))
            } else if (s.startsWith("file://")) {
                path = decodeURIComponent(s.substring(7))
            } else {
                return
            }
            if (!path.endsWith(".desktop")) return
            const q = path.replace(/'/g, "'\\''")
            const script = 'f="$1"; b=$(basename "$f"); IFS=:; '
                + 'for d in "${XDG_DATA_HOME:-$HOME/.local/share}" ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do '
                + 'if [ -f "$d/applications/$b" ]; then echo "applications:$b"; exit 0; fi; done; echo "file://$f"'
            shell.run("sh -c '" + script + "' _ '" + q + "'", out => { if (out) addLauncherAt(out, row) })
        }
        function addLauncherAt(url, row) {
            tasks.requestAddLauncher(url)
            Qt.callLater(() => {
                for (let r = 0; r < repeater.count; r++) {
                    const it = repeater.itemAt(r)
                    if (it && it.model.LauncherUrlWithoutIcon.toString() === url) {
                        if (r !== row) tasks.move(r, Math.min(row, repeater.count - 1))
                        break
                    }
                }
                tasks.syncLaunchers()
            })
        }

        // Fondo de la barra: se estira suavemente con el zoom.
        // Se dibuja en la misma ventana que los iconos visibles (panel en reposo, capa flotante con zoom),
        // así el fondo nunca puede quedar encima de los iconos sin importar qué ventana apile KWin arriba.
        component DockPill: Rectangle {
            readonly property real w: dock.totalWidth() + dock.pad * 2 - dock.gap
            width: Math.round(w)
            height: dock.height - 2
            radius: Math.min(18, height / 2)
            color: Qt.rgba(0.08, 0.08, 0.1, 0.42)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)
        }
        DockPill {
            id: pill
            x: Math.round(dock.width / 2 - w / 2)
            y: 1
            opacity: dock.zoomed ? 0 : 1
        }

        // Icono + indicador, usado en el panel y en la capa flotante
        component DockIcon: Item {
            id: di
            property int slotIndex: 0
            property var source
            property bool running: false
            property bool active: false
            property bool floating: false      // true = copia en la capa flotante (puede salirse hacia arriba)
            readonly property bool isDragged: dock.dragging && slotIndex === dock.dragIndex
            readonly property real size: dock.sizeAt(slotIndex)
            // El icono arrastrado se levanta siguiendo al mouse (solo se ve en la capa flotante)
            readonly property real lift: floating && isDragged
                ? Math.max(0, Math.min(height - size - dock.restBottom - 4,
                                       (dock.height - dock.restBottom - size / 2) - dock.mouseY))
                : 0
            width: size + dock.gap
            Behavior on x {
                enabled: dock.animateSlots && !di.isDragged
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
            // Máscara "squircle" estilo macOS: los iconos que vienen cuadrados (p. ej. Antigravity) quedan con
            // esquinas redondeadas; los que ya son redondeados no se tocan porque tienen margen transparente.
            Rectangle {
                id: iconMask
                width: icon.width; height: icon.height
                radius: width * 0.225
                antialiasing: true
                visible: false
                layer.enabled: true
            }
            Kirigami.Icon {
                id: icon
                width: parent.size; height: parent.size
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: dock.restBottom + di.lift
                source: parent.source
                roundToIconSize: false
                opacity: di.isDragged && dock.removeArmed ? 0.45 : 1
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: iconMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }
            }
            Rectangle {
                visible: parent.running && !di.isDragged
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - dock.restBottom + Math.max(1, (dock.restBottom - height) / 2)
                width: parent.active ? 14 : 4
                height: 4; radius: 2
                color: parent.active ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            }
        }

        // Iconos en reposo dentro del panel
        Item {
            anchors.fill: parent
            opacity: dock.zoomed ? 0 : 1
            DockIcon {
                slotIndex: 0
                source: "start-here-kde-symbolic"
                x: dock.width / 2 + dock.slotX(0)
                height: dock.height
            }
            Repeater {
                id: repeater
                model: tasks
                delegate: DockIcon {
                    required property int index
                    required property var model
                    property int nextChild: 0
                    readonly property bool pinned: model.LauncherUrlWithoutIcon
                        ? tasks.launcherPosition(model.LauncherUrlWithoutIcon) !== -1 : false
                    slotIndex: index + 1
                    source: model.decoration
                    running: !model.IsLauncher
                    active: model.IsActive
                    x: dock.width / 2 + dock.slotX(slotIndex)
                    height: dock.height
                }
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onPressed: mouse => {
                dock.suppressClick = false
                dock.pressIndex = mouse.button === Qt.LeftButton ? dock.indexAtRel(mouse.x - dock.width / 2) : -1
                dock.pressX = mouse.x
                dock.pressY = mouse.y
            }
            onPositionChanged: mouse => {
                // El panel flotante se mueve dentro de su ventana (animación de flotar/anclar) sin avisar:
                // recolocar la capa aquí garantiza que los iconos ampliados coincidan con la barra.
                overlay.place()
                dock.mouseRel = mouse.x - dock.width / 2
                dock.mouseY = mouse.y
                // Solo cuenta como hover si el mouse está sobre la barra visible
                dock.overContent = mouse.x >= pill.x && mouse.x <= pill.x + pill.width
                if (pressed && dock.pressIndex > 0 && !dock.dragging
                        && Math.hypot(mouse.x - dock.pressX, mouse.y - dock.pressY) > 8) {
                    dock.startDrag()
                }
                if (dock.dragging) dock.updateDrag()
            }
            onReleased: dock.endDrag()
            onCanceled: dock.endDrag()
            onExited: dock.overContent = false
            onEntered: overlay.place()
            onClicked: mouse => {
                if (dock.suppressClick) { dock.suppressClick = false; return }
                const i = dock.indexAtRel(mouse.x - dock.width / 2)
                if (i < 0) return
                if (mouse.button === Qt.RightButton) {
                    if (i === 0) return
                    dock.menuModel = dock.taskItem(i).model
                    menuAnchor.x = dock.width / 2 + dock.relX(i)
                    menuAnchor.width = dock.sizeAt(i) + dock.gap
                    menu.index = i - 1
                    menu.openRelative()
                } else if (mouse.button === Qt.MiddleButton) {
                    if (i > 0) tasks.requestNewInstance(tasks.makeModelIndex(i - 1))
                } else {
                    dock.activate(i)
                }
            }
        }

        // Recibe apps arrastradas desde fuera; así Plasma no crea un widget de icono suelto en el panel
        DropArea {
            anchors.fill: parent
            onEntered: drag => {
                if (!drag.hasUrls) { drag.accepted = false; return }
                drag.accept(Qt.CopyAction)
                dock.extDrag = true
                dock.mouseRel = drag.x - dock.width / 2
                overlay.place()
            }
            onPositionChanged: drag => { dock.mouseRel = drag.x - dock.width / 2 }
            onExited: dock.extDrag = false
            onDropped: drop => {
                dock.extDrag = false
                if (!drop.hasUrls) return
                const row = dock.insertRowAt(drop.x - dock.width / 2)
                for (let k = 0; k < drop.urls.length; k++) dock.addDropped(drop.urls[k], row + k)
                drop.accept(Qt.CopyAction)
            }
        }

        Item { id: menuAnchor; height: dock.height }

        PlasmaExtras.Menu {
            id: menu
            property int index: -1
            visualParent: menuAnchor
            placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
            PlasmaExtras.MenuItem {
                text: root.tr("Open new window", "Abrir nueva ventana")
                icon: "window-new"
                onClicked: tasks.requestNewInstance(tasks.makeModelIndex(menu.index))
            }
            PlasmaExtras.MenuItem {
                readonly property bool pinned: dock.menuModel ? tasks.launcherPosition(dock.menuModel.LauncherUrlWithoutIcon) !== -1 : false
                text: pinned ? root.tr("Remove from Dock", "Quitar del Dock") : root.tr("Keep in Dock", "Mantener en el Dock")
                icon: pinned ? "window-unpin" : "window-pin"
                onClicked: {
                    const url = dock.menuModel.LauncherUrlWithoutIcon
                    if (pinned) tasks.requestRemoveLauncher(url)
                    else tasks.requestAddLauncher(url)
                }
            }
            PlasmaExtras.MenuItem {
                text: root.tr("Close", "Cerrar")
                icon: "window-close"
                visible: dock.menuModel ? !dock.menuModel.IsLauncher : false
                onClicked: tasks.requestClose(tasks.makeModelIndex(menu.index))
            }
        }

        // Capa transparente encima del panel: deja que los iconos ampliados se salgan de la barra.
        // No recibe clics ni hover (outputOnly + WindowTransparentForInput), todo eso lo sigue manejando el panel.
        // KWin la trata como otro panel (misma capa que la barra), así que puede quedar debajo o encima de ella;
        // por eso durante el zoom TODO lo visible (fondo + iconos) se dibuja aquí y el panel queda transparente.
        PlasmaCore.Dialog {
            id: overlay
            type: PlasmaCore.Dialog.OnScreenDisplay
            backgroundHints: PlasmaCore.Types.NoBackground
            outputOnly: true
            hideOnWindowDeactivate: false
            readonly property int baseFlags: Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
            flags: baseFlags | Qt.WindowTransparentForInput
            // En Wayland, Plasma Dialog restaura la región de entrada al mostrarse/configurarse y la capa se come el
            // mouse (la barra deja de recibir hover y clics). Volver a poner la flag ya con la ventana creada la arregla:
            // al mostrarse, a los 2 s, y cada vez que esta capa detecte el mouse (MouseArea de autocuración).
            function makeClickThrough() {
                flags = baseFlags
                flags = baseFlags | Qt.WindowTransparentForInput
            }
            onVisibleChanged: if (visible) Qt.callLater(makeClickThrough)
            property Timer fixTimer: Timer { interval: 2000; running: overlay.visible; onTriggered: overlay.makeClickThrough() }
            visible: dock.width > 0

            property bool placed: false
            function place() {
                const p = dock.mapToGlobal(0, 0)
                placed = p.y > 0
                canvas.cx = p.x + dock.width / 2 - dock.Screen.virtualX
                x = dock.Screen.virtualX
                y = Math.round(p.y + dock.height - canvas.height)
            }

            mainItem: Item {
                id: canvas
                width: dock.Screen.width
                height: 220
                Layout.minimumWidth: width; Layout.maximumWidth: width
                Layout.minimumHeight: height; Layout.maximumHeight: height
                property real cx: 0

                // Autocuración: si esta capa llega a recibir el mouse es que Plasma le restauró la región de
                // entrada; en cuanto pasa, se vuelve a hacer transparente y el mouse llega de nuevo a la barra.
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onEntered: overlay.makeClickThrough()
                }

                Item {
                    anchors.fill: parent
                    opacity: dock.zoomed ? 1 : 0
                    DockPill {
                        x: Math.round(canvas.cx - w / 2)
                        y: canvas.height - dock.height + 1
                    }
                    DockIcon {
                        id: homeBig
                        slotIndex: 0
                        floating: true
                        source: "start-here-kde-symbolic"
                        x: canvas.cx + dock.slotX(0)
                        height: canvas.height
                    }
                    Repeater {
                        model: tasks
                        delegate: DockIcon {
                            required property int index
                            required property var model
                            slotIndex: index + 1
                            floating: true
                            source: model.decoration
                            running: !model.IsLauncher
                            active: model.IsActive
                            x: canvas.cx + dock.slotX(slotIndex)
                            height: canvas.height
                            z: isDragged ? 10 : 0
                        }
                    }
                    // Nombre de la app encima del icono, estilo macOS
                    Rectangle {
                        readonly property int i: dock.hoverIndex
                        readonly property real s: i >= 0 ? dock.sizeAt(i) : 0
                        readonly property real lift: dock.dragging
                            ? Math.max(0, Math.min(canvas.height - s - dock.restBottom - 4,
                                                   (dock.height - dock.restBottom - s / 2) - dock.mouseY))
                            : 0
                        visible: i >= 0 && dock.zoom > 0.6
                        x: canvas.cx + (i >= 0 ? dock.slotX(i) : 0) + (s + dock.gap) / 2 - width / 2
                        y: Math.max(0, canvas.height - dock.restBottom - s - lift - 6 - height)
                        z: 20
                        width: label.implicitWidth + 16
                        height: label.implicitHeight + 6
                        radius: height / 2
                        color: Qt.rgba(0.1, 0.1, 0.1, 0.85)
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: dock.removeArmed ? root.tr("Remove from Dock", "Quitar del Dock")
                                  : parent.i === 0 ? root.tr("Applications", "Aplicaciones")
                                  : (parent.i > 0 && dock.taskItem(parent.i) ? (dock.taskItem(parent.i).model.AppName || dock.taskItem(parent.i).model.display) : "")
                            color: "white"
                            font.pointSize: 9
                        }
                    }
                }
            }
        }
        // --- Área clicable del panel ---
        // Plasma calcula la región que recibe el mouse a partir del fondo nativo del panel. Panel Colorizer
        // oculta ese fondo y a veces Plasma no se entera cuando el panel crece: la región se queda con el tamaño
        // inicial (84×84) y casi todo el dock deja pasar el mouse al escritorio (sin hover ni clics).
        // Solución: cuando el tamaño del dock se estabiliza, el panel se ensancha 1 px y vuelve, lo que obliga
        // a Plasma a recalcular la región con el tamaño ya correcto.
        property int jiggle: 0
        Timer {
            id: maskNudge
            interval: 600
            onTriggered: { dock.jiggle = 1; maskRestore.restart() }
        }
        Timer { id: maskRestore; interval: 250; onTriggered: dock.jiggle = 0 }
        Timer { interval: 3000; running: true; onTriggered: maskNudge.restart() }

        onFixedWidthChanged: maskNudge.restart()   // cambió el contenido (apps añadidas/quitadas/abiertas)
        onWidthChanged: overlay.place()
        onHeightChanged: { overlay.place(); maskNudge.restart() }
        Component.onCompleted: Qt.callLater(overlay.place)
        Timer { interval: 500; running: !overlay.placed; repeat: true; onTriggered: overlay.place() }
    }
}
