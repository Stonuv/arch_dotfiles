import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "mirage-control"
    readonly property string dir: Quickshell.shellDir + "/"
    property var info: ({ volume: -1, brightness: -1 })
    readonly property color gold: "#ffcc66"
    readonly property color blue: "#73d0ff"
    readonly property color mint: "#95e6cb"

    IpcHandler {
        target: "panel"
        function close(): void { Qt.quit() }
    }
    Process {
        id: poll
        command: ["python3", root.dir + "status.py"]
        running: true
        stdout: SplitParser { onRead: data => root.info = JSON.parse(data) }
    }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: poll.running = true }
    Timer { id: refresh; interval: 250; onTriggered: poll.running = true }
    function run(args) {
        Quickshell.execDetached(args)
        refresh.restart()
    }
    function launch(args) {
        Quickshell.execDetached(args)
        Qt.quit()
    }
    function power(profile) {
        launch(["bash", root.dir + "../../niri/power.sh", profile ? "profiles" : ""])
    }

    component Label: Text {
        color: "#d9d7ce"
        font.family: "Noto Sans"
        font.pixelSize: 14
        verticalAlignment: Text.AlignVCenter
    }
    component Icon: Label {
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 18
        horizontalAlignment: Text.AlignHCenter
    }
    component Tile: Rectangle {
        id: tile
        required property string symbol
        required property string title
        property string detail: ""
        property color tint: root.gold
        property bool active: false
        signal clicked()
        signal secondary()
        Layout.fillWidth: true
        implicitHeight: detail ? 62 : 42
        radius: 9
        opacity: enabled ? 1 : 0.45
        color: tap.containsMouse ? "#394458" : active ? Qt.tint("#242936", Qt.alpha(tint, .10)) : "#292f3e"
        border.color: tap.containsMouse ? tint : "transparent"
        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: 14; spacing: 12
            Icon { text: tile.symbol; width: 22; anchors.verticalCenter: parent.verticalCenter; color: tile.tint }
            Column {
                Label { text: tile.title; font.weight: Font.DemiBold }
                Label { visible: !!tile.detail; text: tile.detail; font.pixelSize: 12; color: tile.active ? tile.tint : "#adb7c9" }
            }
        }
        MouseArea {
            id: tap
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => event.button === Qt.RightButton ? tile.secondary() : tile.clicked()
        }
    }
    component Level: RowLayout {
        id: level
        required property int value
        required property string symbol
        required property color tint
        property int minimum: 0
        property bool clickable: false
        signal toggle()
        signal commit(int amount)
        enabled: value >= 0
        opacity: enabled ? 1 : .45
        Layout.fillWidth: true
        spacing: 12
        Icon {
            text: level.symbol; color: level.tint
            Layout.preferredWidth: 30
            MouseArea {
                anchors.fill: parent; enabled: level.clickable
                cursorShape: Qt.PointingHandCursor
                onClicked: level.toggle()
            }
        }
        Item {
            Layout.fillWidth: true; implicitHeight: 34
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 7; radius: 4; color: "#40495d"
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, drag.amount / 100))
                    height: parent.height; radius: 4; color: level.tint
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter; x: parent.width - width / 2
                        width: 14; height: 14; radius: 7; color: level.tint
                    }
                }
            }
            MouseArea {
                id: drag
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                property int amount: pressed ? Math.max(level.minimum, Math.min(100, Math.round(100 * mouseX / width))) : level.value
                onReleased: event => level.commit(Math.max(level.minimum, Math.min(100, Math.round(100 * event.x / width))))
            }
        }
        Label { text: level.enabled ? drag.amount + "%" : "—"; Layout.preferredWidth: 47; horizontalAlignment: Text.AlignRight }
    }
    MouseArea {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Qt.quit()
        onClicked: Qt.quit()
    }
    Rectangle {
        id: panel
        anchors { right: parent.right; top: parent.top; rightMargin: 16; topMargin: 52 }
        width: 388; height: content.implicitHeight + 40
        color: "#1f2430"; border.color: "#454e60"; radius: 14
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            id: content
            x: 20; y: 20; width: parent.width - 40
            spacing: 10
            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 6
                Label { text: "Управление"; font.pixelSize: 20; font.bold: true; Layout.fillWidth: true }
                Rectangle {
                    Layout.preferredWidth: 78; Layout.preferredHeight: 26
                    radius: 7; color: "#292f3e"
                    Row {
                        anchors.centerIn: parent; spacing: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 7; height: 7; radius: 4
                            color: root.info.proxy ? root.mint : "#8895ac"
                        }
                        Label { text: "SOCKS"; font.pixelSize: 12 }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: root.launch(["gtk-launch", "v2rayN"])
                    }
                }
                Label { text: root.info.battery || ""; color: "#bae67e"; font.bold: true }
                Icon {
                    text: ""; color: "#adb7c9"; Layout.preferredWidth: 28
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Qt.quit() }
                }
            }
            GridLayout {
                columns: 2; columnSpacing: 10; rowSpacing: 10; uniformCellWidths: true
                Layout.fillWidth: true
                Tile {
                    symbol: ""; title: "Wi-Fi"; tint: root.blue
                    enabled: !!root.info.hasWifi; active: !!root.info.wifi
                    detail: !enabled ? "Недоступно" : active ? "Включён" : "Выключен"
                    onClicked: root.run(["nmcli", "radio", "wifi", active ? "off" : "on"])
                    onSecondary: root.launch(["alacritty", "-e", "nmtui"])
                }
                Tile {
                    symbol: ""; title: "Bluetooth"; tint: "#d4bfff"
                    enabled: !!root.info.hasBluetooth; active: !!root.info.bluetooth
                    detail: !enabled ? "Недоступно" : active ? "Включён" : "Выключен"
                    onClicked: root.run(["bluetoothctl", "power", active ? "off" : "on"])
                    onSecondary: root.launch(["blueman-manager"])
                }
                Tile {
                    symbol: active ? "" : ""; title: "Микрофон"; tint: root.mint
                    enabled: !!root.info.hasMic; active: !!root.info.mic
                    detail: !enabled ? "Недоступно" : active ? "Включён" : "Выключен"
                    onClicked: root.run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"])
                    onSecondary: root.launch(["pavucontrol"])
                }
                Tile {
                    symbol: active ? "" : ""; title: "Уведомления"
                    enabled: !!root.info.hasMako; active: !!root.info.quiet
                    detail: !enabled ? "Недоступно" : active ? "Не беспокоить" : "Включены"
                    onClicked: root.run(["makoctl", "mode", "-t", "do-not-disturb"])
                }
            }
            Level {
                Layout.topMargin: 6
                value: root.info.volume; tint: root.blue; clickable: true
                symbol: root.info.muted || !value ? "󰝟" : ""
                onToggle: root.run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                onCommit: amount => root.run(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", amount + "%"])
            }
            Level {
                value: root.info.brightness; tint: root.gold; minimum: 5; symbol: ""
                onCommit: amount => root.run(["brightnessctl", "-c", "backlight", "set", amount + "%"])
            }
            Tile {
                visible: !!root.info.profile
                symbol: ""; tint: "#bae67e"
                title: "Профиль  ·  " + ({"balanced":"Баланс", "performance":"Производительность", "power-saver":"Экономия"}[root.info.profile] || "")
                onClicked: root.power(true)
            }
            RowLayout {
                spacing: 10; uniformCellSizes: true
                Tile { symbol: ""; title: "Блокировка"; tint: "#adb7c9"; onClicked: root.launch(["swaylock"]) }
                Tile { symbol: ""; title: "Питание"; tint: "#f28779"; onClicked: root.power(false) }
            }
        }
    }
}
