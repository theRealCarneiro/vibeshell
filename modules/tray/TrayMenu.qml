import QtQml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.components

// Menu do item de bandeja desenhado no tema do shell; submenus abrem no lugar, com "voltar".
BarPopup {
    id: root

    required property SystemTrayItem item
    // Textos dos submenus abertos: apps como o nm-applet recriam o menu inteiro a cada atualização,
    // então o caminho é refeito pelo texto em vez de guardar os objetos.
    property var path: []
    readonly property var entries: path.length && levels.count === path.length ? levels.objectAt(path.length - 1).children : rootOpener.children

    function childByText(opener: var, text: string): var {
        return opener?.children.values.find(e => e.text === text) ?? null;
    }

    onOpenChanged: {
        if (!open)
            path = [];
    }

    QsMenuOpener {
        id: rootOpener

        menu: root.open ? root.item.menu : null
    }

    // Cada nível aberto mantém o seu; soltar o pai descarrega os filhos.
    Instantiator {
        id: levels

        model: root.path.length

        QsMenuOpener {
            required property int index

            menu: root.childByText(index === 0 ? rootOpener : levels.objectAt(index - 1), root.path[index])
        }
    }

    ColumnLayout {
        spacing: 2

        MenuRow {
            visible: root.path.length > 0
            label: "Voltar"
            leading: Glyphs.chevronLeft
            onActivated: root.path = root.path.slice(0, -1)
        }

        Repeater {
            model: root.entries

            Item {
                id: entryItem

                required property var modelData
                required property int index
                readonly property bool separator: modelData?.isSeparator ?? false

                Layout.fillWidth: true
                visible: modelData !== null && !(separator && (index === 0 || index === root.entries.values.length - 1))
                implicitWidth: separator ? 0 : row.implicitWidth
                implicitHeight: separator ? 9 : row.implicitHeight

                Rectangle {
                    visible: entryItem.separator
                    anchors.centerIn: parent
                    width: parent.width - 16
                    height: 1
                    color: Theme.alpha(Theme.fg, 0.1)
                }

                MenuRow {
                    id: row

                    readonly property var entry: entryItem.modelData
                    readonly property bool checkable: (entry?.buttonType ?? QsMenuButtonType.None) !== QsMenuButtonType.None

                    visible: !entryItem.separator
                    width: parent.width
                    label: (entry?.text ?? "").replace(/_(.)/g, "$1")
                    icon: entry?.icon ?? ""
                    leading: checkable && entry.checkState === Qt.Checked ? "\u2713" : ""
                    reserveLeading: checkable
                    trailing: entry?.hasChildren ? Glyphs.chevronRight : ""
                    enabled: entry?.enabled ?? false
                    onActivated: {
                        if (entry.hasChildren) {
                            root.path = [...root.path, entry.text];
                        } else {
                            entry.triggered();
                            root.open = false;
                        }
                    }
                }
            }
        }
    }

    component MenuRow: Rectangle {
        id: menuRow

        property string label
        property string icon
        property string leading
        property bool reserveLeading: leading !== ""
        property string trailing

        signal activated

        implicitWidth: Math.max(240, content.implicitWidth + 24)
        implicitHeight: 38
        Layout.fillWidth: true
        radius: 8
        color: mouse.containsMouse && enabled ? Theme.alpha(Theme.selected, 0.2) : "transparent"
        opacity: enabled ? 1 : 0.4

        RowLayout {
            id: content

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            StyledText {
                visible: menuRow.reserveLeading
                text: menuRow.leading
                font.pixelSize: 18
                Layout.preferredWidth: 14
            }

            IconImage {
                visible: menuRow.icon !== ""
                source: menuRow.icon
                implicitSize: 20
            }

            StyledText {
                text: menuRow.label
                font.pixelSize: 18
                Layout.fillWidth: true
            }

            StyledText {
                visible: menuRow.trailing !== ""
                text: menuRow.trailing
                font.pixelSize: 18
            }
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: menuRow.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (menuRow.enabled)
                    menuRow.activated();
            }
        }
    }
}
