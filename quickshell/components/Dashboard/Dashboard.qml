// Dashboard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

BasePopup {
    id: dashboardWindow

    property int currentTab: 0

    readonly property var tabFiles: [
        "OverviewTab.qml",
        "SystemTab.qml",
        "WeatherTab.qml",
        "MusicTab.qml",
        "CalendarTab.qml",
        "WallpapersTab.qml"
    ]

    popupWidth:   950
    popupHeight:  830
    marginTop:    40
    //bgRadius:     28
    bgColor:      Theme.m3_surfaceContainerLow
    borderColor:  Qt.alpha(Theme.m3_outlineVariant, 0.3)
    shadowColor:  Qt.rgba(0, 0, 0, 0.35)
    shadowBlur:   0.8
    shadowOffsetY: 10

    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: 32
        spacing:         28

        // ===== شريط التابات =====
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: 80
            Layout.topMargin:      -12
            Layout.bottomMargin:    10
            color:                  "transparent"

            RowLayout {
                anchors.fill:        parent
                anchors.leftMargin:  15
                anchors.rightMargin: 15
                spacing: 12

                Repeater {
                    model: [
                        { name: "نظرة",  icon: "󰨝" },
                        { name: "النظام",    icon: "󰍛" },
                        { name: "الطقس",     icon: "󰖐" },
                        { name: "الموسيقى",  icon: "󰝚" },
                        { name: "التقويم",   icon: "󰸗" },
                        { name: "الخلفيات",  icon: "󰸉" }
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth:  true
                        Layout.fillHeight: true
                        radius: 20
                        color: dashboardWindow.currentTab === index
                               ? Qt.alpha(Theme.m3_primary, 0.15)
                               : (mouseArea.containsMouse
                                  ? Qt.alpha(Theme.m3_onSurface, 0.05)
                                  : "transparent")
                        Behavior on color { ColorAnimation { duration: 250 } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text:           modelData.icon
                                font.pixelSize: 26
                                color: dashboardWindow.currentTab === index
                                       ? Theme.m3_primary
                                       : Theme.m3_onSurfaceVariant
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text:           modelData.name
                                font.bold:      dashboardWindow.currentTab === index
                                font.pixelSize: 11
                                color: dashboardWindow.currentTab === index
                                       ? Theme.m3_primary
                                       : Theme.m3_onSurfaceVariant
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                        }

                        Rectangle {
                            anchors.bottom:           parent.bottom
                            anchors.bottomMargin:     4
                            anchors.horizontalCenter: parent.horizontalCenter
                            width:  dashboardWindow.currentTab === index ? 24 : 0
                            height: 4; radius: 2
                            color:  Theme.m3_primary
                            Behavior on width {
                                NumberAnimation { duration: 300; easing.type: Easing.OutBack }
                            }
                        }

                        MouseArea {
                            id:           mouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked:    dashboardWindow.currentTab = index
                        }
                    }
                }
            }
        }

        // ===== منطقة المحتوى =====
        Item {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            clip: true

            Loader {
                id: tabLoader
                anchors.fill: parent
                source: Qt.resolvedUrl(dashboardWindow.tabFiles[dashboardWindow.currentTab])

                onLoaded: {
                    if (item) {
                        item.opacity = 0
                        item.x = 30
                        tabTransition.start()
                    }
                }
            }

            ParallelAnimation {
                id: tabTransition
                NumberAnimation {
                    target:   tabLoader.item
                    property: "opacity"
                    to: 1; duration: 400
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target:   tabLoader.item
                    property: "x"
                    to: 0; duration: 500
                    easing.type: Easing.OutQuint
                }
            }
        }
    }
}
