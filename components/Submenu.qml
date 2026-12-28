import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services

// Caixa expansível usada por áudio, energia, Wi-Fi e Bluetooth.
Card {
    id: root

    default property alias items: itemsColumn.data
    property string iconName
    property string title
    property string settingsTitle
    property string settingsCommand

    padH: 8
    padV: 8
    spacing: 4
    Layout.fillWidth: true
    Layout.topMargin: 6

    RowLayout {
        spacing: 8
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Layout.topMargin: 6
        Layout.bottomMargin: 8

        Icon {
            name: root.iconName
        }

        StyledText {
            text: root.title
            font.pixelSize: 22
            Layout.fillWidth: true
        }
    }

    ColumnLayout {
        id: itemsColumn

        spacing: 4
        Layout.fillWidth: true
    }

    Rectangle {
        visible: root.settingsCommand !== ""
        implicitHeight: 1
        color: Theme.alpha(Theme.fg, 0.2)
        Layout.fillWidth: true
        Layout.leftMargin: 10
        Layout.rightMargin: 10
        Layout.topMargin: 6
        Layout.bottomMargin: 4
        z: 1
    }

    QuickRow {
        visible: root.settingsCommand !== ""
        title: root.settingsTitle
        opacity: 0.85
        onClicked: {
            if (Popups.current)
                Popups.current.open = false;
            Quickshell.execDetached(["sh", "-c", root.settingsCommand]);
        }
    }
}
