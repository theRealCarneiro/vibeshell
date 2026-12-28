import QtQuick
import QtQuick.Layouts
import qs

// Escolha única em pílulas lado a lado. options: [{ value, label }].
Rectangle {
    id: root

    property var options: []
    property var current
    property int fontSize: 16

    signal picked(var value)

    implicitHeight: 40
    radius: height / 2
    color: Theme.alpha(Theme.fg, 0.05)

    RowLayout {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 4
        uniformCellSizes: true

        Repeater {
            model: root.options

            Rectangle {
                id: option

                required property var modelData
                readonly property bool selected: root.current === modelData.value

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: height / 2
                color: selected ? Theme.selected : (mouse.containsMouse ? Theme.alpha(Theme.fg, 0.08) : "transparent")

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    text: option.modelData.label
                    color: option.selected ? Theme.selectedFg : Theme.fg
                    font.pixelSize: root.fontSize
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!option.selected)
                            root.picked(option.modelData.value);
                    }
                }
            }
        }
    }
}
