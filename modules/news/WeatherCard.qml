import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services

Card {
    RowLayout {
        spacing: 8
        Layout.fillWidth: true

        Icon {
            name: Weather.iconName
            size: 28
        }

        StyledText {
            text: Weather.locationName
            font.pixelSize: 20
            opacity: 0.95
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }

    StyledText {
        text: Weather.temperature
        font.pixelSize: 26
        opacity: 0.95
    }

    StyledText {
        visible: text !== ""
        text: Weather.summary
        font.pixelSize: 20
        opacity: 0.9
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }

    StyledText {
        visible: text !== ""
        text: Weather.details
        font.pixelSize: 13
        opacity: 0.75
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
}
