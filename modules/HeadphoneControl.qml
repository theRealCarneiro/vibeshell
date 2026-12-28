import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services

// Havit H2015 Pro: bateria na barra; EQ, efeitos, surround e monitor no popup.
BarModule {
    id: root

    readonly property bool editable: Havit.online && Havit.loaded && !Havit.error
    readonly property color tint: !Havit.online || Havit.charging ? Theme.fg : Havit.battery <= 10 ? Theme.error : Havit.battery <= 20 ? Theme.warning : Theme.fg

    visible: Havit.available
    clickable: true
    onClicked: popup.toggle()

    readonly property real barReservedWidth: Havit.online ? headphoneTrigger.implicitWidth - headphoneBattery.implicitWidth + Math.max(headphoneBattery.implicitWidth, headphoneBatteryWide.implicitWidth) : headphoneTrigger.implicitWidth

    Row {
        id: headphoneTrigger

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        opacity: Havit.online ? 1 : 0.4

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "\uf025"
            color: root.tint
        }

        StyledText {
            id: headphoneBattery

            anchors.verticalCenter: parent.verticalCenter
            visible: Havit.online
            text: `${Havit.battery}%`
            color: root.tint
            opacity: 0.9
        }

        StyledText {
            id: headphoneBatteryWide

            visible: false
            text: "100%"
        }
    }

    Tooltip {
        target: root
        text: Havit.online ? `Fone: ${Havit.battery}%${Havit.charging ? " (carregando)" : ""}` : "Fone sem resposta"
        hovered: root.hovered && !popup.open
    }

    BarPopup {
        id: popup

        anchorItem: root
        onOpenChanged: {
            Havit.watching = open;
            if (open)
                Havit.refresh();
        }

        ColumnLayout {
            width: 480
            spacing: 10

            Card {
                Layout.fillWidth: true

                RowLayout {
                    spacing: 14
                    Layout.fillWidth: true

                    StyledText {
                        text: "\uf025"
                        font.pixelSize: 26
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true

                        StyledText {
                            text: "Havit H2015 Pro"
                        }

                        StyledText {
                            text: !Havit.online ? "Desligado ou fora de alcance" : Havit.charging ? "Carregando" : "Conectado"
                            font.pixelSize: 14
                            opacity: 0.65
                        }
                    }

                    Row {
                        visible: Havit.online
                        spacing: 4

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            glyph: Havit.charging ? Glyphs.batteryCharging : Glyphs.batteryLevel(Havit.battery)
                            color: root.tint
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${Havit.battery}%`
                            font.pixelSize: 22
                        }
                    }
                }
            }

            StyledText {
                visible: Havit.error !== "" && Havit.online
                text: Havit.error
                textFormat: Text.PlainText
                color: Theme.warning
                font.pixelSize: 14
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Flickable {
                id: flick

                readonly property real maxHeight: Math.max(280, (popup.screen?.height ?? 1080) - 280)

                visible: Havit.loaded
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(controls.implicitHeight, maxHeight)
                contentWidth: width
                contentHeight: controls.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                ColumnLayout {
                    id: controls

                    width: flick.width - (flick.interactive ? 10 : 0)
                    spacing: 10
                    enabled: root.editable
                    opacity: root.editable ? 1 : 0.45

                SettingRow {
                    title: "7.1 surround"
                    subtitle: "Áudio espacial no dongle"

                    ToggleSwitch {
                        checked: Havit.surround
                        onToggled: Havit.setSurround(!checked)
                    }
                }

                Card {
                    spacing: 8
                    Layout.fillWidth: true

                    StyledText {
                        text: "Efeito"
                        font.pixelSize: 18
                    }

                    Segmented {
                        Layout.fillWidth: true
                        options: Havit.effects.map((label, i) => ({
                                    value: i,
                                    label: label
                                }))
                        current: Havit.effect
                        fontSize: 15
                        onPicked: v => Havit.setEffect(v)
                    }
                }

                Card {
                    spacing: 10
                    Layout.fillWidth: true

                    RowLayout {
                        Layout.fillWidth: true

                        StyledText {
                            text: "Equalizador"
                            font.pixelSize: 18
                            Layout.fillWidth: true
                        }

                        StyledText {
                            text: "Zerar"
                            font.pixelSize: 15
                            opacity: resetMouse.containsMouse ? 1 : 0.7

                            MouseArea {
                                id: resetMouse

                                anchors.fill: parent
                                anchors.margins: -8
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Havit.resetEq()
                            }
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        spacing: 6

                        Repeater {
                            model: Havit.eqPresets

                            Rectangle {
                                id: chip

                                required property string modelData
                                required property int index
                                readonly property bool selected: Havit.eqId === index

                                implicitWidth: chipText.implicitWidth + 22
                                implicitHeight: 30
                                radius: height / 2
                                color: selected ? Theme.selected : (chipMouse.containsMouse ? Theme.alpha(Theme.fg, 0.12) : Theme.alpha(Theme.fg, 0.06))

                                StyledText {
                                    id: chipText

                                    anchors.centerIn: parent
                                    text: chip.modelData
                                    color: chip.selected ? Theme.selectedFg : Theme.fg
                                    font.pixelSize: 15
                                }

                                MouseArea {
                                    id: chipMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (!chip.selected)
                                            Havit.setEq(chip.index);
                                    }
                                }
                            }
                        }
                    }

                    Repeater {
                        model: Havit.eqFreqs

                        RowLayout {
                            id: band

                            required property int modelData
                            required property int index
                            readonly property int gain: Havit.shownEq[index] ?? 0

                            spacing: 10
                            Layout.fillWidth: true

                            StyledText {
                                text: band.modelData >= 1000 ? `${band.modelData / 1000}k` : `${band.modelData}`
                                font.pixelSize: 14
                                opacity: 0.7
                                horizontalAlignment: Text.AlignRight
                                Layout.preferredWidth: 36
                            }

                            StyledSlider {
                                id: slider

                                from: -12
                                to: 12
                                stepSize: 1
                                snapMode: Slider.SnapAlways
                                Layout.fillWidth: true
                                onPressedChanged: {
                                    if (!pressed && Math.round(value) !== band.gain)
                                        Havit.setBand(band.index, Math.round(value));
                                }

                                Binding on value {
                                    value: band.gain
                                    when: !slider.pressed
                                }
                            }

                            StyledText {
                                text: `${Math.round(slider.value) > 0 ? "+" : ""}${Math.round(slider.value)}`
                                font.pixelSize: 14
                                horizontalAlignment: Text.AlignRight
                                Layout.preferredWidth: 28
                            }
                        }
                    }
                }

                Card {
                    spacing: 8
                    Layout.fillWidth: true

                    SettingRow {
                        title: "Ouvir o microfone"
                        subtitle: "Retorno no próprio fone"

                        ToggleSwitch {
                            checked: Havit.monitor
                            onToggled: Havit.setMonitor(!checked, Havit.monitorVol)
                        }
                    }

                    RowLayout {
                        visible: Havit.monitor
                        spacing: 10
                        Layout.fillWidth: true

                        StyledSlider {
                            id: monitorSlider

                            from: 0
                            to: 100
                            Layout.fillWidth: true
                            onPressedChanged: {
                                if (!pressed && Math.round(value) !== Havit.monitorVol)
                                    Havit.setMonitor(true, Math.round(value));
                            }

                            Binding on value {
                                value: Havit.monitorVol
                                when: !monitorSlider.pressed
                            }
                        }

                        StyledText {
                            text: `${Math.round(monitorSlider.value)}%`
                            font.pixelSize: 16
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: 48
                        }
                    }
                    }
                }

                ScrollBar.vertical: ScrollBar {
                    visible: flick.interactive
                    policy: ScrollBar.AsNeeded
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: Theme.alpha(Theme.fg, 0.3)
                    }
                    background: Item {}
                }
            }

            QuickRow {
                title: "Mais opções"
                subtitle: "Abrir a janela do havit-gtk"
                glyph: Glyphs.chevronRight
                Layout.fillWidth: true
                onClicked: {
                    popup.open = false;
                    Quickshell.execDetached(["havit-gtk"]);
                }
            }
        }
    }
}
