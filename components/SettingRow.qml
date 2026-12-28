import QtQuick
import QtQuick.Layouts
import qs

// Título (e subtítulo) à esquerda, controle à direita.
RowLayout {
    id: root

    property string title
    property string subtitle
    default property alias control: slot.data

    spacing: 12
    Layout.fillWidth: true

    ColumnLayout {
        spacing: 0
        Layout.fillWidth: true

        StyledText {
            text: root.title
            font.pixelSize: 16
            Layout.fillWidth: true
        }

        StyledText {
            visible: root.subtitle !== ""
            text: root.subtitle
            font.pixelSize: 13
            opacity: 0.6
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    Item {
        id: slot

        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
