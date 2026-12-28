import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: root

    property string title
    property string subtitle
    property string glyph
    property bool interactive: true

    signal clicked

    Layout.fillWidth: true
    implicitHeight: row.implicitHeight + 16
    radius: 8
    color: interactive && mouse.containsMouse ? Theme.alpha(Theme.selected, 0.12) : "transparent"

    RowLayout {
        id: row

        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        StyledText {
            visible: root.glyph !== ""
            text: root.glyph
            font.pixelSize: 18
            Layout.preferredWidth: 28
        }

        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true

            StyledText {
                text: root.title
                font.pixelSize: 18
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            StyledText {
                visible: root.subtitle !== ""
                text: root.subtitle
                font.pixelSize: 12
                opacity: 0.65
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
