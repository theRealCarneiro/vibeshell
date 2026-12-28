import QtQuick
import qs

// Botão "›" / "⌄" que abre e fecha um submenu.
Rectangle {
    id: root

    property bool expanded: false

    signal clicked

    implicitWidth: 26
    implicitHeight: 26
    radius: height / 2
    color: mouse.containsMouse ? Theme.alpha(Theme.selected, 0.12) : "transparent"

    StyledText {
        anchors.centerIn: parent
        text: root.expanded ? Glyphs.chevronDown : Glyphs.chevronRight
        font.pixelSize: 18
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
