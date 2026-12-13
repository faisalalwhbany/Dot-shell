// UpdatesModule.qml
import QtQuick
import QtQuick.Layouts
//import QtQuick.Controls
import Quickshell
import qs.services
import qs.themes 1.0

Item {
    id: updatesRoot

    readonly property bool busy: UpdatesService.isChecking || UpdatesService.updating

    implicitWidth:  UpdatesService.hasUpdates || busy ? pill.implicitWidth : 0
    implicitHeight: 34

    opacity: implicitWidth > 0 ? 1.0 : 0.0
    Behavior on implicitWidth { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 0.35 } }
    Behavior on opacity       { NumberAnimation { duration: 300 } }

    BarPill {
        id: pill
        anchors.fill:   parent
        implicitWidth:  countRow.implicitWidth + 20
        isError:        !UpdatesService.hasError
        pillHeight:     34

        opacity: mouseHandler.enabled ? 1.0 : 0.6
        Behavior on opacity { NumberAnimation { duration: 200 } }

        MouseArea {
            id: mouseHandler
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            enabled:      !UpdatesService.updating

            onClicked: {
                if (UpdatesService.hasUpdates) {
                    popupLoader.loading = true
                    if (popupLoader.item) popupLoader.item.toggle()
                } else if (!UpdatesService.isChecking) {
                    UpdatesService.checkUpdates()
                }
            }

            /*ToolTip.visible: containsMouse
            ToolTip.delay:   500
            ToolTip.text: UpdatesService.updating
                ? "جارٍ تثبيت التحديثات..."
                : UpdatesService.isChecking
                    ? "جارٍ فحص التحديثات..."
                    : UpdatesService.hasError
                        ? "فشل فحص التحديثات — انقر لإعادة المحاولة"
                        : UpdatesService.hasUpdates
                            ? "انقر لعرض التحديثات المتاحة"
                            : "لا توجد تحديثات — انقر للفحص"*/
        }

        RowLayout {
            id: countRow
            anchors.centerIn: parent
            spacing: 6

            Text {
                text: UpdatesService.hasError ? "󰀦" : "󰚰"
                font.pixelSize: 14
                color: UpdatesService.hasError ? Theme.m3_error : pill.derivedFg
                Behavior on color { ColorAnimation { duration: 200 } }

                RotationAnimation on rotation {
                    from: 0; to: 360; duration: 1000
                    loops:   Animation.Infinite
                    running: updatesRoot.busy
                }
            }

            Text {
                text:           UpdatesService.totalCount
                font.pixelSize: 12; font.weight: Font.DemiBold
                color:          pill.derivedFg
                visible:        UpdatesService.hasUpdates
                scale:          1.0
                onTextChanged:  bounceAnim.restart()
                SequentialAnimation {
                    id: bounceAnim
                    NumberAnimation { target: parent; property: "scale"; to: 1.4; duration: 150; easing.type: Easing.OutBack }
                    NumberAnimation { target: parent; property: "scale"; to: 1.0; duration: 200; easing.type: Easing.OutBack; easing.overshoot: 0.5 }
                }
            }

            Text {
                text: UpdatesService.updating
                    ? "جاري التثبيت..."
                    : UpdatesService.isChecking
                        ? "جاري الفحص..."
                        : UpdatesService.hasError
                            ? "فشل الفحص"
                            : (UpdatesService.totalCount === 1 ? "تحديث" : "تحديثات")
                font.pixelSize: 11; font.weight: Font.Medium
                color: Qt.alpha(pill.derivedFg, 0.80)
            }
        }
    }

    LazyLoader {
        id: popupLoader
        loading: false

        UpdatesPopup {
            updateCount:        UpdatesService.updateCount
            aurUpdateCount:     UpdatesService.aurUpdateCount
            flatpakUpdateCount: UpdatesService.flatpakUpdateCount
            updatesList:        UpdatesService.updatesList
            aurUpdatesList:     UpdatesService.aurUpdatesList
            flatpakUpdatesList: UpdatesService.flatpakUpdatesList
            packages:           UpdatesService.allUpdatesList
            isChecking:         UpdatesService.isChecking
            callerItem:         pill

            onRefreshRequested:    UpdatesService.checkUpdates()
            onUpgradeAllRequested: UpdatesService.upgradeAll()
        }
    }
}