import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services

// Teclado: monta os controles a partir das configurações que o firmware anuncia.
BarModule {
    id: root

    readonly property var groupNames: ({
            "Indicators": "Indicadores",
            "Idle": "Inatividade",
            "Cable RGB": "RGB no cabo",
            "Wireless RGB": "RGB sem fio",
            "Typing": "Digitação",
            "Status": "Estado",
            "LED bright": "Brilho dos LEDs",
            "Wireless": "Sem fio"
        })

    function groupTitle(group: string): string {
        return groupNames[group] ?? (group || "Geral");
    }

    visible: Keyboard.installed
    clickable: true
    onClicked: popup.toggle()

    readonly property var peripheral: Peripherals.forCommand("kbd-settings")
    readonly property string batteryText: {
        if (peripheral) {
            if (peripheral.disconnected || isNaN(peripheral.percentage))
                return "";
            return `${Math.round(peripheral.percentage)}%`;
        }
        const battery = Keyboard.find("Status/Battery %");
        return battery ? `${battery.value}%` : "";
    }
    readonly property color tint: peripheral?.critical ? Theme.error : peripheral?.low ? Theme.warning : Theme.fg

    readonly property real barReservedWidth: keyboardBattery.visible ? keyboardTrigger.implicitWidth - keyboardBattery.implicitWidth + Math.max(keyboardBattery.implicitWidth, keyboardBatteryWide.implicitWidth) : keyboardTrigger.implicitWidth

    Row {
        id: keyboardTrigger

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        opacity: peripheral ? (peripheral.offline ? 0.4 : 1) : (Keyboard.available ? 1 : 0.4)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "\uf11c"
            color: root.tint
        }

        StyledText {
            id: keyboardBattery

            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.batteryText
            color: root.tint
            opacity: 0.9
        }

        StyledText {
            id: keyboardBatteryWide

            visible: false
            text: "100%"
        }
    }

    Tooltip {
        target: root
        text: root.peripheral?.tooltip ?? "Teclado"
        hovered: root.hovered && !popup.open
    }

    BarPopup {
        id: popup

        anchorItem: root
        onOpenChanged: {
            if (open)
                Keyboard.refresh();
        }

        ColumnLayout {
            id: panel

            property string selectedGroup: ""
            readonly property string expanded: Keyboard.groups.includes(selectedGroup) ? selectedGroup : (Keyboard.groups[0] ?? "")

            width: 480
            spacing: 10

            Card {
                Layout.fillWidth: true

                RowLayout {
                    spacing: 14
                    Layout.fillWidth: true

                    StyledText {
                        text: "\uf11c"
                        font.pixelSize: 26
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true

                        StyledText {
                            text: "Teclado"
                        }

                        StyledText {
                            text: {
                                if (Keyboard.saving)
                                    return "Salvando…";
                                if (Keyboard.reading)
                                    return "Lendo configurações…";
                                if (!Keyboard.available)
                                    return "Indisponível";
                                const parts = [];
                                const mode = Keyboard.find("Status/Mode");
                                const battery = Keyboard.find("Status/Battery %");
                                if (mode)
                                    parts.push(mode.text);
                                if (battery)
                                    parts.push(`Bateria ${battery.text}%`);
                                return parts.length ? parts.join(" · ") : `${Keyboard.settings.length} configurações`;
                            }
                            font.pixelSize: 14
                            opacity: 0.65
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    Rectangle {
                        implicitWidth: 36
                        implicitHeight: 36
                        radius: 18
                        color: refreshMouse.containsMouse ? Theme.alpha(Theme.fg, 0.1) : Theme.alpha(Theme.fg, 0.05)

                        StyledText {
                            anchors.centerIn: parent
                            text: "\u21bb"
                            font.pixelSize: 26
                            opacity: Keyboard.busy ? 0.4 : 1
                        }

                        MouseArea {
                            id: refreshMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Keyboard.refresh()
                        }
                    }
                }
            }

            StyledText {
                visible: Keyboard.error !== ""
                text: Keyboard.error
                textFormat: Text.PlainText
                color: Theme.warning
                font.pixelSize: 14
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Flow {
                visible: Keyboard.loaded
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                spacing: 6

                Repeater {
                    model: Keyboard.groups

                    Rectangle {
                        id: tab

                        required property string modelData
                        readonly property bool selected: panel.expanded === modelData

                        implicitWidth: tabText.implicitWidth + 24
                        implicitHeight: 32
                        radius: 16
                        color: selected ? Theme.selected : (tabMouse.containsMouse ? Theme.alpha(Theme.fg, 0.12) : Theme.alpha(Theme.fg, 0.06))

                        StyledText {
                            id: tabText

                            anchors.centerIn: parent
                            text: root.groupTitle(tab.modelData)
                            textFormat: Text.PlainText
                            color: tab.selected ? Theme.selectedFg : Theme.fg
                            font.pixelSize: 15
                        }

                        MouseArea {
                            id: tabMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                panel.selectedGroup = tab.modelData;
                                flick.contentY = 0;
                            }
                        }
                    }
                }
            }

            Flickable {
                id: flick

                readonly property real maxHeight: Math.max(300, (popup.screen?.height ?? 1080) - 300)

                visible: Keyboard.loaded
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(groupList.implicitHeight, maxHeight)
                contentWidth: width
                contentHeight: groupList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                ColumnLayout {
                    id: groupList

                    width: flick.width - (flick.interactive ? 10 : 0)
                    spacing: 8

                    Repeater {
                        model: Keyboard.groups

                        GroupCard {
                            required property string modelData

                            group: modelData
                            visible: expanded
                            Layout.fillWidth: true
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
                subtitle: "Abrir a janela do kbd-settings"
                glyph: Glyphs.chevronRight
                Layout.fillWidth: true
                onClicked: {
                    popup.open = false;
                    Quickshell.execDetached(["kbd-settings", "gui"]);
                }
            }
        }
    }

    component GroupCard: Card {
        id: groupCard

        required property string group
        readonly property bool expanded: panel.expanded === group
        readonly property var names: Keyboard.groupMembers[group] ?? []
        readonly property var hue: Keyboard.find(`${group}/Hue`)
        readonly property var sat: Keyboard.find(`${group}/Sat`)
        readonly property var val: Keyboard.find(`${group}/Val`)
        readonly property bool hasColor: hue !== null && sat !== null && val !== null && hue.type === "uint" && sat.type === "uint" && val.type === "uint" && hue.max > 0 && sat.max > 0 && val.max > 0

        spacing: 12
        padV: 12

        RowLayout {
            visible: groupCard.hasColor
            spacing: 10
            Layout.fillWidth: true

            Rectangle {
                implicitWidth: 20
                implicitHeight: 20
                radius: 10
                color: groupCard.hasColor ? Qt.hsva(groupCard.hue.value / groupCard.hue.max, groupCard.sat.value / groupCard.sat.max, groupCard.val.value / groupCard.val.max, 1) : "transparent"
                border.width: 1
                border.color: Theme.alpha(Theme.fg, 0.25)
            }

            StyledText {
                text: "Cor"
                font.pixelSize: 16
            }
        }

        ColumnLayout {
            visible: groupCard.expanded
            spacing: 14
            Layout.fillWidth: true

            Repeater {
                model: groupCard.expanded ? groupCard.names : []

                SettingControl {
                    required property string modelData

                    name: modelData
                    Layout.fillWidth: true
                }
            }
        }
    }

    component SettingControl: ColumnLayout {
        id: control

        required property string name
        readonly property var setting: Keyboard.find(name)
        readonly property string label: name.indexOf("/") >= 0 ? name.substring(name.indexOf("/") + 1) : name
        readonly property bool readOnly: setting?.read_only ?? true
        readonly property string type: setting?.type ?? ""
        readonly property bool editable: Keyboard.available && !readOnly

        spacing: 8

        // Leitura e booleanos: nome à esquerda, valor à direita.
        readonly property bool isSlider: !readOnly && type === "uint" && (setting?.max ?? 0) > (setting?.min ?? 0)
        readonly property bool isEnum: !readOnly && type === "enum"
        readonly property bool isToggle: !readOnly && type === "bool"

        RowLayout {
            visible: !control.isSlider && !control.isEnum
            Layout.fillWidth: true
            spacing: 12

            StyledText {
                text: control.label
                textFormat: Text.PlainText
                font.pixelSize: 16
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ToggleSwitch {
                visible: control.isToggle
                checked: (control.setting?.value ?? 0) !== 0
                enabled: control.editable
                opacity: enabled ? 1 : 0.45
                onToggled: Keyboard.setValue(control.name, checked ? 0 : 1, checked ? "off" : "on")
            }

            StyledText {
                visible: !control.isToggle
                text: control.setting?.text ?? ""
                textFormat: Text.PlainText
                font.pixelSize: 16
                opacity: 0.75
            }
        }

        // Enumerações: uma opção por botão.
        ColumnLayout {
            visible: control.isEnum
            enabled: control.editable
            opacity: enabled ? 1 : 0.45
            spacing: 8
            Layout.fillWidth: true

            StyledText {
                text: control.label
                textFormat: Text.PlainText
                font.pixelSize: 16
                Layout.fillWidth: true
            }

            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                spacing: 6

                Repeater {
                    model: control.setting?.options ?? []

                    Rectangle {
                        id: chip

                        required property string modelData
                        readonly property bool selected: control.setting?.text === modelData

                        implicitWidth: Math.min(chipText.implicitWidth + 24, parent ? parent.width : chipText.implicitWidth + 24)
                        implicitHeight: chipText.implicitHeight + 12
                        radius: 10
                        color: selected ? Theme.selected : (chipMouse.containsMouse ? Theme.alpha(Theme.fg, 0.12) : Theme.alpha(Theme.fg, 0.06))

                        StyledText {
                            id: chipText

                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, chip.parent ? chip.parent.width - 24 : implicitWidth)
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            text: chip.modelData
                            textFormat: Text.PlainText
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
                                    Keyboard.setValue(control.name, control.setting.options.indexOf(chip.modelData), chip.modelData);
                            }
                        }
                    }
                }
            }
        }

        // Números: controle deslizante e campo para digitar o valor exato.
        ColumnLayout {
            visible: control.isSlider
            enabled: control.editable
            opacity: enabled ? 1 : 0.45
            spacing: 6
            Layout.fillWidth: true

            StyledText {
                text: control.label
                textFormat: Text.PlainText
                font.pixelSize: 16
                Layout.fillWidth: true
            }

            RowLayout {
                spacing: 12
                Layout.fillWidth: true

                StyledSlider {
                    id: slider

                    from: control.setting?.min ?? 0
                    to: Math.max((control.setting?.max ?? 1), from + 1)
                    stepSize: 1
                    snapMode: Slider.SnapAlways
                    Layout.fillWidth: true
                    onPressedChanged: {
                        if (!pressed) {
                            const v = Math.round(value);
                            Keyboard.setValue(control.name, v, String(v));
                        }
                    }

                    Binding on value {
                        value: control.setting?.value ?? 0
                        when: !slider.pressed
                    }
                }

                Rectangle {
                    implicitWidth: 76
                    implicitHeight: 32
                    radius: 8
                    color: Theme.alpha(Theme.fg, 0.08)
                    border.width: 1
                    border.color: numberInput.invalid ? Theme.error : numberInput.activeFocus ? Theme.selected : "transparent"

                    TextInput {
                        id: numberInput

                        property bool invalid: false

                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.fg
                        selectionColor: Theme.selected
                        selectedTextColor: Theme.selectedFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                        selectByMouse: true
                        maximumLength: 5
                        validator: RegularExpressionValidator {
                            regularExpression: /[0-9]*/
                        }

                        Binding on text {
                            value: String(Math.round(slider.value))
                            when: !numberInput.activeFocus || slider.pressed
                        }

                        function commit() {
                            const s = control.setting;
                            if (!s)
                                return;
                            const v = Number(text);
                            if (text === "" || !Number.isInteger(v) || v < s.min || v > s.max) {
                                invalid = true;
                                return;
                            }
                            invalid = false;
                            Keyboard.setValue(control.name, v, String(v));
                            parent.focus = false;
                            focus = false;
                        }

                        onAccepted: commit()
                        onActiveFocusChanged: {
                            if (!activeFocus)
                                invalid = false;
                        }
                        Keys.onEscapePressed: event => {
                            if (text !== String(control.setting?.value ?? "")) {
                                focus = false;
                                event.accepted = true;
                            } else {
                                event.accepted = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
