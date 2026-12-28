import QtQuick
import qs
import qs.components

// Uso na barra, com a temperatura do mesmo componente logo ao lado.
// A largura reserva três dígitos; a folga entra entre ícone, valor e temperatura.
Item {
    id: root

    property string iconName: ""
    property string glyph: ""
    property string value: ""
    property string reserve: "100%"
    property string temp: ""
    property color tempColor: Theme.fg

    readonly property real baseSpacing: 6
    readonly property int gaps: root.temp !== "" ? 2 : 1
    readonly property real visibleBodies: icon.implicitWidth + valueText.implicitWidth + (root.temp !== "" ? tempText.implicitWidth : 0)
    readonly property real reservedBodies: icon.implicitWidth + Math.max(valueText.implicitWidth, widest.implicitWidth) + (root.temp !== "" ? Math.max(tempText.implicitWidth, tempWide.implicitWidth) : 0)
    readonly property real reservedWidth: reservedBodies + gaps * baseSpacing

    implicitWidth: reservedWidth
    implicitHeight: face.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Row {
        id: face

        width: parent.width
        spacing: baseSpacing + Math.max(0, reservedBodies - visibleBodies) / gaps

        Icon {
            id: icon

            anchors.verticalCenter: parent.verticalCenter
            name: root.iconName
            glyph: root.glyph !== "" ? root.glyph : Glyphs.get(root.iconName)
        }

        StyledText {
            id: valueText

            anchors.verticalCenter: parent.verticalCenter
            text: root.value
            opacity: 0.9
        }

        StyledText {
            id: tempText

            anchors.verticalCenter: parent.verticalCenter
            visible: root.temp !== ""
            text: root.temp
            color: root.tempColor
            opacity: 0.9
        }
    }

    // Mede com o mesmo texto da barra: o negrito sintético fica mais largo que o TextMetrics.
    StyledText {
        id: widest

        visible: false
        text: root.reserve
    }

    StyledText {
        id: tempWide

        visible: false
        text: "100°"
    }
}
