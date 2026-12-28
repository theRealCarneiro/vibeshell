import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.modules.news

BarModule {
    id: root

    clickable: true
    onClicked: popup.toggle()

    SystemClock {
        id: clock

        precision: SystemClock.Seconds
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, Config.clock.format)
    }

    BarPopup {
        id: popup

        anchorItem: root

        RowLayout {
            width: 680
            spacing: 14

            UpdatesList {
                Layout.preferredWidth: 360
                Layout.fillHeight: true
            }

            ColumnLayout {
                spacing: 10
                Layout.fillWidth: true
                Layout.fillHeight: true

                Calendar {
                    Layout.fillWidth: true
                }

                Item {
                    Layout.fillHeight: true
                }

                WeatherCard {
                    Layout.fillWidth: true
                }
            }
        }
    }
}
