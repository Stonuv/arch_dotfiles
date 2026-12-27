import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "#55080d17"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "ayu-wallpapers"
    readonly property string script: Quickshell.shellDir + "/../../ayu/wallpaper.py"
    readonly property color accent: "#ffcc66"
    property var gallery: ({items: [], theme: "", folder: ""})
    property string errorText: ""

    IpcHandler {
        target: "panel"
        function close(): void { Qt.quit() }
    }
    Process {
        id: scan
        command: ["python3", root.script, "list"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                root.gallery = JSON.parse(data)
                grid.currentIndex = Math.max(0, root.gallery.items.findIndex(item => item.active))
                grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)
            }
        }
        onExited: code => { if (code) root.errorText = "Не удалось прочитать папку обоев" }
    }
    Process {
        id: apply
        onExited: code => {
            if (code === 0) Qt.quit()
            else root.errorText = "Не удалось открыть изображение. Выбери другое."
        }
    }
    function choose(action, path) {
        if (apply.running || scan.running) return
        errorText = ""
        apply.command = ["python3", script, action].concat(path ? [path] : [])
        apply.running = true
    }

    component Label: Text {
        font.family: "Noto Sans"
        font.pixelSize: 14
        color: "#d9d7ce"
        textFormat: Text.PlainText
    }
    component Button: Rectangle {
        id: button
        property alias label: caption.text
        property color tint: "#d9d7ce"
        signal clicked()
        implicitWidth: caption.implicitWidth + 28
        implicitHeight: 36
        radius: 8
        color: touch.containsMouse ? "#394458" : "#292f3e"
        Label { id: caption; anchors.centerIn: parent; color: button.tint }
        MouseArea {
            id: touch
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
    MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(912, root.width - 48)
        height: layout.implicitHeight + 44
        radius: 16
        color: "#1f2430"
        border.color: "#454e60"
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            id: layout
            x: 22; y: 22; width: parent.width - 44
            spacing: 16
            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                Label { text: "Обои"; font.pixelSize: 23; font.bold: true }
                Label { text: root.gallery.theme; color: root.accent }
                Item { Layout.fillWidth: true }
                Button {
                    label: "Открыть папку"; tint: "#73d0ff"
                    enabled: !!root.gallery.folder
                    onClicked: {
                        Quickshell.execDetached(["thunar", root.gallery.folder])
                        Qt.quit()
                    }
                }
                Button { label: "✕"; onClicked: Qt.quit() }
            }
            GridView {
                id: grid
                Layout.fillWidth: true
                readonly property int columns: width < 670 ? 2 : 3
                cellWidth: Math.floor(width / columns)
                cellHeight: Math.round((cellWidth - 20) * 0.625) + 52
                Layout.preferredHeight: Math.min(Math.max(1, Math.ceil(count / columns)) * cellHeight,
                                                  Math.min(cellHeight * 3, root.height - 230))
                model: root.gallery.items
                clip: true
                focus: true
                boundsBehavior: Flickable.StopAtBounds
                Keys.onEscapePressed: Qt.quit()
                Keys.onReturnPressed: { if (currentItem) root.choose("set", currentItem.modelData.path) }
                Keys.onEnterPressed: { if (currentItem) root.choose("set", currentItem.modelData.path) }
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 5
                        radius: 10
                        color: pointer.containsMouse ? "#343c4d" : "#292f3e"
                        border.color: card.GridView.isCurrentItem ? root.accent : pointer.containsMouse ? "#73d0ff" : "#454e60"
                        border.width: card.GridView.isCurrentItem ? 2 : 1
                        Image {
                            id: preview
                            x: 5; y: 5; width: parent.width - 10; height: parent.height - 42
                            source: card.modelData.url
                            asynchronous: true
                            sourceSize.width: 620
                            sourceSize.height: 400
                            fillMode: Image.PreserveAspectCrop
                            clip: true
                        }
                        Label {
                            anchors.centerIn: preview
                            visible: preview.status === Image.Error
                            text: "Нет предпросмотра"
                        }
                        Label {
                            anchors { left: parent.left; right: mark.left; bottom: parent.bottom; margins: 10 }
                            text: card.modelData.name
                            elide: Text.ElideMiddle
                        }
                        Label {
                            id: mark
                            anchors { bottom: parent.bottom; right: parent.right; margins: 10 }
                            color: "#95e6cb"
                            text: card.modelData.active ? "✓ Выбрано" : ""
                        }
                        MouseArea {
                            id: pointer
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                grid.currentIndex = card.index
                                root.choose("set", card.modelData.path)
                            }
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: root.errorText ? "#f28779" : "#adb7c9"
                    text: root.errorText || (scan.running ? "Загрузка…" : apply.running ? "Применяю…" : "← ↑ ↓ →   Выбор     Enter   Применить     Esc   Закрыть")
                    font.pixelSize: 13
                }
                Button { label: "По умолчанию"; onClicked: root.choose("reset") }
                Button { label: "Случайные"; tint: root.accent; onClicked: root.choose("random") }
            }
        }
    }
}
