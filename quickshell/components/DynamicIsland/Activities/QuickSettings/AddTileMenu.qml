// AddTileMenu.qml
// ── نافذة إضافة الأزرار بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.components.controlcenter

Item {
    id: menuRoot

    property var qsRoot: null
    property var tileRenderer: null

    readonly property var availableTiles: menuRoot.qsRoot?.availableTiles ?? []

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── شريط فرعي يوضح عدد الأزرار المتبقية ──
        RowLayout {
            Layout.fillWidth: true
            visible: menuRoot.availableTiles.length > 0
            spacing: 8

            Rectangle {
                height: 28
                radius: 14
                Layout.preferredWidth: countRow.implicitWidth + 18
                color: Qt.alpha(Theme.m3_primary, 0.12)

                RowLayout {
                    id: countRow
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialSymbol {
                        icon: "widgets"
                        size: 15
                        color: Theme.m3_primary
                    }

                    Text {
                        text: menuRoot.availableTiles.length + " أزرار متاحة للإضافة"
                        color: Theme.m3_primary
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // ── قائمة الأزرار القابلة للإضافة ──
        ListView {
            id: addTileList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 10
            model: menuRoot.availableTiles
            visible: menuRoot.availableTiles.length > 0
            boundsBehavior: Flickable.DragAndOvershootBounds

            delegate: Rectangle {
                id: addItem
                required property string modelData
                width: ListView.view.width
                height: 68

                // تحول الاستدارة (Expressive Shape Morphing)
                radius: addMouse.pressed ? 34 : (addMouse.containsMouse ? 26 : 20)

                color: addMouse.pressed
                    ? Theme.m3_primaryContainer
                    : (addMouse.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer)

                border.width: addMouse.containsMouse ? 1.5 : 0
                border.color: Qt.alpha(Theme.m3_primary, 0.4)

                scale: addMouse.pressed ? 0.96 : (addMouse.containsMouse ? 1.01 : 1.0)

                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                Behavior on scale { SpringAnimation { spring: 8; damping: 0.45 } }
                Behavior on color { ColorAnimation { duration: 160 } }

                readonly property var def: menuRoot.tileRenderer
                    ? menuRoot.tileRenderer.tileDefFor(modelData, menuRoot.qsRoot)
                    : ({ icon: "help", label: modelData, active: false })

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 14

                    // حاوية الأيقونة (Squircle Container)
                    Rectangle {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44
                        radius: addMouse.containsMouse ? 22 : 14
                        color: addMouse.pressed
                            ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.12)
                            : Qt.alpha(Theme.m3_primary, 0.14)

                        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: addItem.def.icon
                            size: 22
                            filled: addItem.def.active || addMouse.containsMouse
                            color: addMouse.pressed ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: addItem.def.label
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: addMouse.pressed ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "انقر للإضافة إلى الشبكة السريعة"
                            font.pixelSize: 11
                            color: addMouse.pressed
                                ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.7)
                                : Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    // زر الإضافة بتأثير Morphing
                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: addMouse.pressed ? 12 : (addMouse.containsMouse ? 14 : 19)
                        color: addMouse.pressed
                            ? Theme.m3_primary
                            : (addMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer)
                        scale: addMouse.containsMouse ? 1.08 : 1.0

                        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                        Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "add"
                            size: 20
                            iconWeight: 600
                            color: (addMouse.pressed || addMouse.containsMouse)
                                ? Theme.m3_onPrimary
                                : Theme.m3_onPrimaryContainer
                        }
                    }
                }

                MouseArea {
                    id: addMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        menuRoot.qsRoot?.controls?.addTile?.(addItem.modelData)
                        if (menuRoot.availableTiles.length === 0) menuRoot.qsRoot?.closeMenu()
                    }
                }
            }
        }

        // ── حالة اكتمال جميع الأزرار (Expressive Empty State) ──
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: menuRoot.availableTiles.length === 0

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 12

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 68
                    height: 68
                    radius: 24
                    color: Qt.alpha(Theme.m3_primary, 0.14)

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "check_circle"
                        size: 34
                        filled: true
                        color: Theme.m3_primary
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "تمت إضافة جميع الأزرار المتاحة"
                    color: Theme.m3_onSurface
                    font.pixelSize: 15
                    font.weight: Font.Bold
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "جميع أدوات التحكم السريع موجودة في اللوحة"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 12
                }
            }
        }
    }
}