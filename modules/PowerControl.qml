import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services

// Dell G15: modo de energia e temperatura na barra; modos, G-Mode e ventoinhas no popup.
BarModule {
    id: root

    readonly property string activeMode: G15.pendingMode || G15.mode

    visible: G15.available
    clickable: true
    onClicked: popup.toggle()

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            glyph: G15.current?.glyph ?? "?"
            color: G15.gMode ? Theme.accent : Theme.fg
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: G15.cpuTemp !== null ? `${G15.cpuTemp}°` : "…"
            opacity: 0.9
        }
    }

    BarPopup {
        id: popup

        anchorItem: root
        onOpenChanged: G15.watching = open

        ColumnLayout {
            width: 420
            spacing: 10

            // G-Mode em destaque: é o atalho mais usado (tecla G do teclado também alterna).
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 72
                radius: Theme.radius
                color: G15.gMode ? Theme.selected : (gMouse.containsMouse ? Theme.alpha(Theme.fg, 0.1) : Theme.alpha(Theme.fg, 0.05))

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    spacing: 14

                    StyledText {
                        text: G15.gModeInfo.glyph
                        color: G15.gMode ? Theme.selectedFg : Theme.fg
                        font.pixelSize: 52
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true

                        StyledText {
                            text: "G-Mode"
                            color: G15.gMode ? Theme.selectedFg : Theme.fg
                        }

                        StyledText {
                            text: G15.gMode ? "Ventoinhas e potência no máximo" : "Desligado"
                            color: G15.gMode ? Theme.selectedFg : Theme.fg
                            font.pixelSize: 15
                            opacity: 0.7
                        }
                    }

                    Switch {
                        checked: G15.gMode
                    }
                }

                MouseArea {
                    id: gMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: G15.toggleGMode()
                }
            }

            GridLayout {
                columns: 3
                rowSpacing: 8
                columnSpacing: 8
                uniformCellWidths: true
                Layout.fillWidth: true

                Repeater {
                    model: G15.modes

                    ModeChip {
                        required property var modelData

                        mode: modelData
                        Layout.fillWidth: true
                    }
                }
            }

            GridLayout {
                columns: 2
                rowSpacing: 8
                columnSpacing: 8
                uniformCellWidths: true
                Layout.fillWidth: true

                Reading {
                    glyph: "\uf2c9"
                    title: "CPU"
                    value: G15.cpuTemp !== null ? `${G15.cpuTemp}°C` : "…"
                }

                Reading {
                    glyph: "\uf2c9"
                    title: "GPU"
                    value: G15.gpuTemp !== null ? `${G15.gpuTemp}°C` : "…"
                }

                Reading {
                    glyph: "\u2724"
                    title: "Ventoinha CPU"
                    value: G15.fan1Rpm !== null ? `${G15.fan1Rpm} rpm` : "…"
                }

                Reading {
                    glyph: "\u2724"
                    title: "Ventoinha GPU"
                    value: G15.fan2Rpm !== null ? `${G15.fan2Rpm} rpm` : "…"
                }
            }

            Card {
                visible: root.activeMode === "MANUAL"
                spacing: 10
                Layout.fillWidth: true

                StyledText {
                    text: "Ventoinhas"
                    font.pixelSize: 18
                }

                FanSlider {
                    fan: 1
                    title: "CPU"
                    boost: G15.fan1Boost
                }

                FanSlider {
                    fan: 2
                    title: "GPU"
                    boost: G15.fan2Boost
                }
            }
        }
    }

    component ModeChip: Rectangle {
        id: chip

        required property var mode
        readonly property bool selected: root.activeMode === mode.id
        readonly property color textColor: selected ? Theme.selectedFg : Theme.fg

        implicitHeight: 76
        radius: Theme.radius
        color: selected ? Theme.selected : (chipMouse.containsMouse ? Theme.alpha(Theme.fg, 0.1) : Theme.alpha(Theme.fg, 0.05))
        opacity: G15.pendingMode === mode.id ? 0.7 : 1

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 4

            StyledText {
                text: chip.mode.glyph
                color: chip.textColor
                Layout.alignment: Qt.AlignHCenter
            }

            StyledText {
                text: chip.mode.label
                color: chip.textColor
                font.pixelSize: 15
                Layout.alignment: Qt.AlignHCenter
            }
        }

        MouseArea {
            id: chipMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!chip.selected)
                    G15.setMode(chip.mode.id);
            }
        }
    }

    component Reading: Rectangle {
        id: reading

        property string glyph
        property string title
        property string value

        Layout.fillWidth: true
        implicitHeight: 56
        radius: Theme.radius
        color: Theme.alpha(Theme.fg, 0.05)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 10

            StyledText {
                text: reading.glyph
                opacity: 0.8
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true

                StyledText {
                    text: reading.title
                    font.pixelSize: 14
                    opacity: 0.65
                }

                StyledText {
                    text: reading.value
                    font.pixelSize: 20
                }
            }
        }
    }

    component FanSlider: RowLayout {
        id: fanRow

        property int fan
        property string title
        property int boost

        spacing: 10
        Layout.fillWidth: true

        StyledText {
            text: fanRow.title
            font.pixelSize: 16
            Layout.preferredWidth: 40
        }

        StyledSlider {
            id: slider

            from: 0
            to: 255
            Layout.fillWidth: true
            onPressedChanged: {
                if (!pressed)
                    G15.setFanBoost(fanRow.fan, value);
            }

            Binding on value {
                value: fanRow.boost
                when: !slider.pressed
            }
        }

        StyledText {
            text: `${Math.round(slider.value / 2.55)}%`
            font.pixelSize: 16
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: 48
        }
    }

    // Interruptor só visual; o clique é do bloco inteiro.
    component Switch: Rectangle {
        property bool checked

        implicitWidth: 46
        implicitHeight: 26
        radius: height / 2
        color: checked ? Theme.alpha(Theme.selectedFg, 0.35) : Theme.alpha(Theme.fg, 0.15)

        Rectangle {
            x: parent.checked ? parent.width - width - 4 : 4
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 9
            color: Theme.fg

            Behavior on x {
                NumberAnimation {
                    duration: 120
                }
            }
        }
    }
}
