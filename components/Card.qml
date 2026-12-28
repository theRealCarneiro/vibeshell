import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: root

    default property alias content: layout.data
    property alias spacing: layout.spacing
    property int padH: 14
    property int padV: 12

    color: Theme.alpha(Theme.fg, 0.05)
    radius: Theme.radius
    implicitWidth: layout.implicitWidth + 2 * padH
    implicitHeight: layout.implicitHeight + 2 * padV

    ColumnLayout {
        id: layout

        anchors {
            fill: parent
            leftMargin: root.padH
            rightMargin: root.padH
            topMargin: root.padV
            bottomMargin: root.padV
        }
        spacing: 8
    }
}
