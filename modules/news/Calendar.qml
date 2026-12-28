import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs
import qs.components

ColumnLayout {
    id: root

    readonly property var locale: Qt.locale("pt_BR")
    readonly property date today: clock.date
    property int month: today.getMonth()
    property int year: today.getFullYear()
    property date selectedDate: today

    function shiftMonth(delta: int) {
        const d = new Date(year, month + delta, 1);
        month = d.getMonth();
        year = d.getFullYear();
    }

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    spacing: 4

    SystemClock {
        id: clock

        precision: SystemClock.Hours
    }

    component NavButton: Rectangle {
        id: nav

        property string label

        signal clicked

        implicitWidth: 32
        implicitHeight: 32
        radius: 8
        color: navMouse.containsMouse ? Theme.alpha(Theme.fg, 0.1) : "transparent"

        StyledText {
            anchors.centerIn: parent
            text: nav.label
            font.pixelSize: 20
        }

        MouseArea {
            id: navMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }

    RowLayout {
        Layout.fillWidth: true

        NavButton {
            label: "‹"
            onClicked: root.shiftMonth(-1)
        }

        StyledText {
            text: `${root.locale.standaloneMonthName(root.month)} ${root.year}`
            font.pixelSize: 20
            horizontalAlignment: Text.AlignHCenter
            font.capitalization: Font.Capitalize
            Layout.fillWidth: true

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.month = root.today.getMonth();
                    root.year = root.today.getFullYear();
                }
            }
        }

        NavButton {
            label: "›"
            onClicked: root.shiftMonth(1)
        }
    }

    DayOfWeekRow {
        locale: root.locale
        Layout.fillWidth: true

        delegate: StyledText {
            required property string shortName

            text: shortName
            font.pixelSize: 16
            opacity: 0.7
            horizontalAlignment: Text.AlignHCenter
        }
    }

    MonthGrid {
        id: grid

        month: root.month
        year: root.year
        locale: root.locale
        spacing: 2
        Layout.fillWidth: true
        Layout.preferredHeight: 6 * 34 + 5 * spacing

        delegate: Rectangle {
            id: cell

            required property date date
            required property int day
            required property int month
            required property bool today

            readonly property bool selected: root.sameDay(date, root.selectedDate)

            radius: 8
            opacity: month === grid.month ? 1 : 0.35
            color: selected ? Theme.selected : cellMouse.containsMouse ? Theme.alpha(Theme.selected, 0.18) : "transparent"

            StyledText {
                anchors.centerIn: parent
                text: cell.day
                font.pixelSize: 20
                color: cell.selected ? Theme.selectedFg : cell.today ? Theme.accent : Theme.fg
            }

            MouseArea {
                id: cellMouse

                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.selectedDate = cell.date
            }
        }
    }
}
