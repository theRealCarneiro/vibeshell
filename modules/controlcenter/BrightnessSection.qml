import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services

RowLayout {
    spacing: 8
    Layout.fillWidth: true

    Icon {
        name: Brightness.iconName
        size: 24
        Layout.preferredWidth: 32
    }

    StyledSlider {
        from: 0
        to: 1
        stepSize: 0.01
        value: Brightness.available ? Brightness.value : 0
        enabled: Brightness.available
        Layout.fillWidth: true
        onMoved: Brightness.set(value)
    }
}
