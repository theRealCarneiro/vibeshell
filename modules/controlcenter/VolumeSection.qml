import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.components

// Slider de volume + lista de dispositivos, para saída (isSink) ou entrada.
ColumnLayout {
    id: root

    required property bool isSink
    property bool expanded: false
    property string settingsCommand

    signal toggleExpanded

    readonly property PwNode node: isSink ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
    readonly property real volume: node?.audio?.volume ?? 0
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink === isSink)

    readonly property string iconName: {
        const prefix = isSink ? "audio-volume" : "audio-input-microphone";
        if (muted || volume <= 0)
            return `${prefix}-muted-symbolic`;
        if (volume < 0.5)
            return `${prefix}-low-symbolic`;
        if (volume < 1)
            return `${prefix}-medium-symbolic`;
        return `${prefix}-high-symbolic`;
    }

    spacing: 6
    Layout.fillWidth: true

    PwObjectTracker {
        objects: [root.node]
    }

    RowLayout {
        spacing: 8
        Layout.fillWidth: true

        Icon {
            name: root.iconName
            size: 24
            Layout.preferredWidth: 32

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.node?.audio)
                        root.node.audio.muted = !root.node.audio.muted;
                }
            }
        }

        StyledSlider {
            from: 0
            to: 1.5
            stepSize: 0.01
            value: root.volume
            enabled: root.node?.audio != null
            Layout.fillWidth: true
            onMoved: root.node.audio.volume = value
        }

        ArrowButton {
            expanded: root.expanded
            onClicked: root.toggleExpanded()
        }
    }

    Submenu {
        visible: root.expanded
        iconName: root.isSink ? "audio-speakers-symbolic" : "audio-input-microphone-symbolic"
        title: root.isSink ? "Dispositivo de reprodução" : "Dispositivo de gravação"
        settingsTitle: root.isSink ? "Configurações de áudio" : "Configurações de gravação"
        settingsCommand: root.settingsCommand

        QuickRow {
            visible: root.devices.length === 0
            interactive: false
            title: root.isSink ? "Nenhuma saída encontrada" : "Nenhuma entrada encontrada"
            opacity: 0.65
        }

        Repeater {
            model: root.devices

            QuickRow {
                required property PwNode modelData

                title: `${modelData === root.node ? "✓ " : ""}${modelData.description || modelData.name}`
                onClicked: {
                    if (root.isSink)
                        Pipewire.preferredDefaultAudioSink = modelData;
                    else
                        Pipewire.preferredDefaultAudioSource = modelData;
                }
            }
        }
    }
}
