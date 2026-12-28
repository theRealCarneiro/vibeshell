import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules

PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property var registry: ({
            workspaces: workspacesComponent,
            clock: clockComponent,
            cpu: cpuComponent,
            memory: memoryComponent,
            gpu: gpuComponent,
            controlCenter: controlCenterComponent,
            peripherals: peripheralsComponent,
            tray: trayComponent,
            g15: g15Component,
            pantera: panteraComponent,
            keyboard: keyboardComponent,
            devices: devicesComponent,
            havit: havitComponent,
            storage: storageComponent
        })

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Config.bar.height
    color: "transparent"
    WlrLayershell.namespace: "vibeshell"

    Component {
        id: workspacesComponent

        Workspaces {
            bar: root
        }
    }

    Component {
        id: clockComponent

        Clock {}
    }

    Component {
        id: cpuComponent

        CpuStats {}
    }

    Component {
        id: memoryComponent

        MemoryStats {}
    }

    Component {
        id: gpuComponent

        GpuStats {}
    }

    Component {
        id: controlCenterComponent

        ControlCenter {}
    }

    Component {
        id: peripheralsComponent

        PeripheralBatteries {}
    }

    Component {
        id: trayComponent

        Tray {}
    }

    Component {
        id: g15Component

        PowerControl {}
    }

    Component {
        id: panteraComponent

        MouseControl {}
    }

    Component {
        id: keyboardComponent

        KeyboardControl {}
    }

    Component {
        id: devicesComponent

        DeviceControls {}
    }

    Component {
        id: havitComponent

        HeadphoneControl {}
    }

    Component {
        id: storageComponent

        Storage {}
    }

    Component {
        id: moduleLoader

        Loader {
            required property string modelData

            sourceComponent: root.registry[modelData] ?? null
            Component.onCompleted: {
                if (!root.registry[modelData])
                    console.warn(`[bar] módulo desconhecido: ${modelData}`);
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: Config.bar.left
            delegate: moduleLoader
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: Config.bar.center
            delegate: moduleLoader
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: Config.bar.right
            delegate: moduleLoader
        }
    }
}
