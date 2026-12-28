import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.components

Card {
    id: root

    property var lines: []

    FileView {
        id: file

        path: Config.clock.updates_path
        printErrors: false
        onLoaded: root.lines = text().split("\n").map(line => line.trim()).filter(line => line.length > 0)
        onLoadFailed: root.lines = []
    }

    Timer {
        interval: Config.clock.updates_poll_seconds * 1000
        running: true
        repeat: true
        onTriggered: file.reload()
    }

    RowLayout {
        spacing: 8
        Layout.fillWidth: true

        Icon {
            name: "package-x-generic-symbolic"
            size: 20
        }

        StyledText {
            text: "Atualizações"
            font.pixelSize: 20
            opacity: 0.95
            Layout.fillWidth: true
        }
    }

    StyledText {
        visible: root.lines.length === 0
        text: "Nenhum pacote pendente"
        font.pixelSize: 20
        opacity: 0.7
        Layout.fillWidth: true
    }

    ListView {
        id: list

        visible: root.lines.length > 0
        clip: true
        spacing: 6
        model: root.lines
        boundsBehavior: Flickable.StopAtBounds
        Layout.fillWidth: true
        Layout.fillHeight: true

        ScrollBar.vertical: ScrollBar {}

        delegate: StyledText {
            required property string modelData

            width: ListView.view.width
            text: modelData
            font.pixelSize: 20
            opacity: 0.9
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        }
    }
}
