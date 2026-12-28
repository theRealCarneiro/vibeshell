import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services

// Fallen Pantera: bateria na barra; DPI, polling, sensor e LED no popup.
BarModule {
    id: root

    readonly property bool editable: Pantera.awake && !Pantera.error
    readonly property var swatches: ["ff0000", "ff7a00", "ffd400", "00ff40", "00e5ff", "0050ff", "a000ff", "ff00b4", "ffffff"]

    visible: Pantera.available
    clickable: true
    onClicked: popup.toggle()

    readonly property real barReservedWidth: Pantera.online ? mouseTrigger.implicitWidth - mouseBattery.implicitWidth + Math.max(mouseBattery.implicitWidth, mouseBatteryWide.implicitWidth) : mouseTrigger.implicitWidth

    Row {
        id: mouseTrigger

        readonly property color tint: !Pantera.online || Pantera.charging ? Theme.fg : Pantera.battery <= 10 ? Theme.error : Pantera.battery <= 20 ? Theme.warning : Theme.fg

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        opacity: Pantera.online ? 1 : 0.4

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "\u{1f439}\uFE0E"
            color: mouseTrigger.tint
        }

        StyledText {
            id: mouseBattery

            anchors.verticalCenter: parent.verticalCenter
            visible: Pantera.online
            text: `${Pantera.battery}%`
            color: mouseTrigger.tint
            opacity: 0.9
        }

        StyledText {
            id: mouseBatteryWide

            visible: false
            text: "100%"
        }
    }

    BarPopup {
        id: popup

        anchorItem: root
        onOpenChanged: {
            Pantera.watching = open;
            if (open)
                Pantera.refresh();
            else
                sections.open = "";
        }

        ColumnLayout {
            id: sections

            property string open: ""

            width: 440
            spacing: 10

            // Cabeçalho: nome, bateria e estado da conexão.
            Card {
                Layout.fillWidth: true

                RowLayout {
                    spacing: 14
                    Layout.fillWidth: true

                    StyledText {
                        text: "\u{1f439}\uFE0E"
                        font.pixelSize: 52
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true

                        StyledText {
                            text: "Fallen Pantera"
                        }

                        StyledText {
                            text: !Pantera.online ? "Desligado ou fora de alcance" : !Pantera.awake ? "Dormindo: mexa o mouse para editar" : Pantera.polling ? `${Pantera.polling} Hz · ${Pantera.stages} estágio${Pantera.stages > 1 ? "s" : ""} de DPI` : ""
                            font.pixelSize: 14
                            opacity: 0.65
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    Row {
                        visible: Pantera.online
                        spacing: 4

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            glyph: Pantera.charging ? Glyphs.batteryCharging : Glyphs.batteryLevel(Pantera.battery)
                            color: Pantera.battery <= 10 ? Theme.error : Pantera.battery <= 20 ? Theme.warning : Theme.fg
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${Pantera.battery}%`
                            font.pixelSize: 22
                        }
                    }
                }
            }

            StyledText {
                visible: Pantera.error !== "" && Pantera.online
                text: Pantera.error
                color: Theme.warning
                font.pixelSize: 14
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ColumnLayout {
                spacing: 10
                enabled: root.editable
                opacity: root.editable ? 1 : 0.45
                visible: Pantera.loaded
                Layout.fillWidth: true

                // DPI: estágios ativos em pílulas; o slider edita o estágio selecionado.
                Card {
                    spacing: 10
                    Layout.fillWidth: true

                    RowLayout {
                        Layout.fillWidth: true

                        StyledText {
                            text: "DPI"
                            font.pixelSize: 18
                            Layout.fillWidth: true
                        }

                        Stepper {
                            value: Pantera.stages
                            from: 1
                            to: 8
                            suffix: Pantera.stages > 1 ? " estágios" : " estágio"
                            onChanged: v => Pantera.setStages(v)
                        }
                    }

                    Segmented {
                        Layout.fillWidth: true
                        options: Pantera.dpi.slice(0, Pantera.stages).map((d, i) => ({
                                    value: i,
                                    label: String(d)
                                }))
                        current: Pantera.current
                        fontSize: Pantera.stages > 5 ? 13 : 16
                        onPicked: v => Pantera.setStage(v)
                    }

                    RowLayout {
                        spacing: 10
                        Layout.fillWidth: true

                        StyledSlider {
                            id: dpiSlider

                            from: 100
                            to: Config.pantera.max_dpi
                            stepSize: 50
                            snapMode: Slider.SnapAlways
                            Layout.fillWidth: true
                            onPressedChanged: {
                                if (!pressed && value !== Pantera.currentDpi)
                                    Pantera.setDpi(Pantera.current, value);
                            }

                            Binding on value {
                                value: Pantera.currentDpi
                                when: !dpiSlider.pressed
                            }
                        }

                        StyledText {
                            text: Math.round(dpiSlider.value)
                            font.pixelSize: 16
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: 56
                        }
                    }
                }

                Card {
                    spacing: 8
                    Layout.fillWidth: true

                    StyledText {
                        text: "Polling rate"
                        font.pixelSize: 18
                    }

                    Segmented {
                        Layout.fillWidth: true
                        options: [125, 250, 500, 1000].map(hz => ({
                                    value: hz,
                                    label: `${hz} Hz`
                                }))
                        current: Pantera.polling
                        onPicked: v => Pantera.setPolling(v)
                    }
                }

                Section {
                    name: "sensor"
                    title: "Sensor"
                    summary: `LOD ${Pantera.lod} mm · debounce ${Pantera.debounce} ms`

                    SettingRow {
                        title: "Motion sync"
                        subtitle: "Movimento mais estável, um pouco mais de latência"

                        ToggleSwitch {
                            checked: Pantera.motionSync
                            onToggled: Pantera.setOption("motion_sync", !checked)
                        }
                    }

                    SettingRow {
                        title: "Angle snapping"
                        subtitle: "Endireita linhas horizontais e verticais"

                        ToggleSwitch {
                            checked: Pantera.angleSnap
                            onToggled: Pantera.setOption("angle_snap", !checked)
                        }
                    }

                    SettingRow {
                        title: "Ripple control"
                        subtitle: "Suaviza tremidas em DPI alto"

                        ToggleSwitch {
                            checked: Pantera.ripple
                            onToggled: Pantera.setOption("ripple", !checked)
                        }
                    }

                    SettingRow {
                        title: "LOD"
                        subtitle: "Altura em que o sensor para de ler"

                        Segmented {
                            implicitWidth: 150
                            options: [1, 2].map(v => ({
                                        value: v,
                                        label: `${v} mm`
                                    }))
                            current: Pantera.lod
                            fontSize: 15
                            onPicked: v => Pantera.setOption("lod", v)
                        }
                    }

                    SettingRow {
                        title: "Debounce"
                        subtitle: "Abaixo de 8 ms pode dar clique duplo"

                        Stepper {
                            value: Pantera.debounce
                            from: 0
                            to: 30
                            suffix: " ms"
                            onChanged: v => Pantera.setOption("debounce", v)
                        }
                    }
                }

                Section {
                    name: "led"
                    title: "LED"
                    summary: Pantera.ledModes.find(m => m.value === Pantera.led.mode)?.label ?? ""

                    Flow {
                        spacing: 6
                        Layout.fillWidth: true

                        Repeater {
                            model: Pantera.ledModes

                            Chip {
                                required property var modelData

                                label: modelData.label
                                selected: Pantera.led.mode === modelData.value
                                onClicked: Pantera.setLed({
                                    mode: modelData.value
                                })
                            }
                        }
                    }

                    Row {
                        visible: Pantera.coloredLedModes.includes(Pantera.led.mode)
                        spacing: 8

                        Repeater {
                            model: root.swatches

                            Rectangle {
                                id: swatch

                                required property string modelData
                                readonly property bool selected: Pantera.led.color === modelData

                                width: 30
                                height: 30
                                radius: 15
                                color: "#" + modelData
                                border.width: selected ? 3 : 1
                                border.color: selected ? Theme.fg : Theme.border

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Pantera.setLed({
                                        color: swatch.modelData
                                    })
                                }
                            }
                        }
                    }

                    SettingRow {
                        visible: Pantera.led.mode !== "off"
                        title: "Brilho"

                        LevelSlider {
                            level: Pantera.led.brightness
                            onCommitted: v => Pantera.setLed({
                                brightness: v
                            })
                        }
                    }

                    SettingRow {
                        visible: Pantera.led.mode !== "off" && Pantera.led.mode !== "steady"
                        title: "Velocidade"

                        LevelSlider {
                            level: Pantera.led.speed
                            onCommitted: v => Pantera.setLed({
                                speed: v
                            })
                        }
                    }

                    SettingRow {
                        visible: Pantera.led.mode !== "off"
                        title: "Apagar ao mexer"

                        ToggleSwitch {
                            checked: Pantera.ledOffMoving
                            onToggled: Pantera.setOption("led_off_moving", !checked)
                        }
                    }
                }
            }

            QuickRow {
                title: "Mais opções"
                subtitle: "Botões, sono e perfis no pantera-gtk"
                glyph: Glyphs.chevronRight
                Layout.fillWidth: true
                onClicked: {
                    popup.open = false;
                    Quickshell.execDetached(Config.pantera.settings_command);
                }
            }
        }
    }

    // Bloco que abre e fecha; só um aberto por vez.
    component Section: Card {
        id: section

        required property string name
        property string title
        property string summary
        default property alias body: bodyColumn.data
        readonly property bool expanded: sections.open === name

        spacing: 10
        Layout.fillWidth: true

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                text: section.title
                font.pixelSize: 18
            }

            StyledText {
                text: section.summary
                font.pixelSize: 14
                opacity: 0.6
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                Layout.fillWidth: true
            }

            StyledText {
                text: section.expanded ? Glyphs.chevronDown : Glyphs.chevronRight
                font.pixelSize: 18
            }

            TapHandler {
                cursorShape: Qt.PointingHandCursor
                onTapped: sections.open = section.expanded ? "" : section.name
            }
        }

        ColumnLayout {
            id: bodyColumn

            visible: section.expanded
            spacing: 12
            Layout.fillWidth: true
        }
    }

    component Chip: Rectangle {
        id: chip

        property string label
        property bool selected

        signal clicked

        implicitWidth: chipText.implicitWidth + 24
        implicitHeight: 32
        radius: height / 2
        color: selected ? Theme.selected : (chipMouse.containsMouse ? Theme.alpha(Theme.fg, 0.12) : Theme.alpha(Theme.fg, 0.06))

        StyledText {
            id: chipText

            anchors.centerIn: parent
            text: chip.label
            color: chip.selected ? Theme.selectedFg : Theme.fg
            font.pixelSize: 15
        }

        MouseArea {
            id: chipMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component Stepper: Row {
        id: stepper

        property int value
        property int from
        property int to
        property string suffix

        signal changed(int value)

        spacing: 8

        Chip {
            label: "−"
            enabled: stepper.value > stepper.from
            opacity: enabled ? 1 : 0.4
            onClicked: stepper.changed(stepper.value - 1)
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: `${stepper.value}${stepper.suffix}`
            font.pixelSize: 16
        }

        Chip {
            label: "+"
            enabled: stepper.value < stepper.to
            opacity: enabled ? 1 : 0.4
            onClicked: stepper.changed(stepper.value + 1)
        }
    }

    component LevelSlider: Row {
        id: levelRow

        property int level

        signal committed(int value)

        spacing: 8

        StyledSlider {
            id: levelSlider

            width: 150
            anchors.verticalCenter: parent.verticalCenter
            from: 1
            to: 10
            stepSize: 1
            snapMode: Slider.SnapAlways
            onPressedChanged: {
                if (!pressed && value !== levelRow.level)
                    levelRow.committed(value);
            }

            Binding on value {
                value: levelRow.level
                when: !levelSlider.pressed
            }
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(levelSlider.value)
            font.pixelSize: 16
            width: 22
        }
    }
}
