import QtQuick
import QtQuick.Layouts
import qs
import qs.components

Card {
    id: root

    property string iconName
    property string glyph: ""
    property string title
    property var lines: []

    padV: 10

    RowLayout {
        spacing: 8
        Layout.fillWidth: true

        Icon {
            name: root.iconName
            glyph: root.glyph !== "" ? root.glyph : Glyphs.get(root.iconName)
            size: 28
        }

        StyledText {
            text: root.title
            font.pixelSize: 18
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }

    ColumnLayout {
        spacing: 2
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.alignment: Qt.AlignVCenter

        Repeater {
            model: root.lines

            StyledText {
                required property string modelData
                required property int index

                visible: modelData !== ""
                text: modelData
                font.pixelSize: index === 0 ? 22 : 14
                opacity: index === 0 ? 1 : 0.75
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }
        }
    }
}
