import QtQuick
import QtQuick.Layouts
import qs
import qs.components

// Botão de Wi-Fi/Bluetooth: metade principal liga/desliga, "›" abre o submenu.
Rectangle {
    id: root

    property string iconName
    property string title
    property string subtitle
    property bool active: false
    property bool expanded: false

    signal toggled
    signal expandClicked

    readonly property color textColor: active ? Theme.selectedFg : Theme.fg

    implicitHeight: 64
    radius: height / 2
    color: active ? Theme.selected : Theme.alpha(Theme.fg, 0.05)

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Rectangle {
                width: parent.width + root.radius
                height: parent.height
                radius: root.radius
                color: Theme.alpha(Theme.fg, 0.08)
                visible: mainMouse.containsMouse
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 8
                spacing: 8

                Icon {
                    name: root.iconName
                }

                ColumnLayout {
                    spacing: 0
                    Layout.fillWidth: true

                    StyledText {
                        text: root.title
                        color: root.textColor
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    StyledText {
                        text: root.subtitle
                        color: root.textColor
                        font.pixelSize: 15
                        opacity: 0.65
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }

            MouseArea {
                id: mainMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggled()
            }
        }

        Rectangle {
            implicitWidth: 1
            Layout.fillHeight: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            color: root.active ? Theme.alpha(Theme.selectedFg, 0.25) : Theme.alpha(Theme.fg, 0.12)
        }

        Item {
            implicitWidth: 40
            Layout.fillHeight: true
            clip: true

            Rectangle {
                x: -root.radius
                width: parent.width + root.radius
                height: parent.height
                radius: root.radius
                color: Theme.alpha(Theme.fg, 0.08)
                visible: expandMouse.containsMouse || root.expanded
            }

            StyledText {
                anchors.centerIn: parent
                text: root.expanded ? Glyphs.chevronDown : Glyphs.chevronRight
                color: root.textColor
            }

            MouseArea {
                id: expandMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expandClicked()
            }
        }
    }
}
