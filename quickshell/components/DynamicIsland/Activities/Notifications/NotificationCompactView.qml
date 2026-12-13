// NotificationCompactView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: compactRoot
    property var activity: null
    anchors.fill: parent

    readonly property bool isMuted: compactRoot.activity?.meta?.isMuted ?? NotificationService.effectiveDnd
    readonly property int totalCount: compactRoot.activity?.meta?.totalCount
                                      ?? compactRoot.activity?.meta?.items?.length
                                      ?? 0
    readonly property var firstItem: compactRoot.activity?.meta?.items?.[0] ?? null
    readonly property string rawFirstIcon: {
        const ic = (firstItem?.appIcon || firstItem?.image || "").trim()
        return (ic === "" || ic === "dialog-information") ? "" : ic
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: compactRoot.isMuted ? 10 : 15
            color: compactRoot.isMuted
                   ? Qt.alpha(Theme.m3_error, 0.22)
                   : Qt.alpha(Theme.m3_primary, 0.2)

            Behavior on radius { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 200 } }

            Image {
                id: compactAppImg
                anchors.fill: parent
                anchors.margins: 5
                source: (!compactRoot.isMuted && compactRoot.rawFirstIcon !== "")
                        ? NotificationService.resolveIcon(compactRoot.rawFirstIcon) : ""
                sourceSize: Qt.size(24, 24)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: status === Image.Ready && !compactRoot.isMuted
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: compactAppImg.status !== Image.Ready || compactRoot.isMuted
                icon: compactRoot.isMuted ? "notifications_off" : "notifications"
                size: 17
                filled: true
                animateChange: true
                color: compactRoot.isMuted ? Theme.m3_error : Theme.m3_primary
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: compactRoot.activity?.title ?? "الإشعارات"
                color: Theme.m3_onSurface
                font.pixelSize: 13
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: compactRoot.activity?.subtitle ?? ""
                color: Qt.alpha(Theme.m3_onSurface, 0.68)
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: compactRoot.totalCount > 0
            radius: height / 2
            Layout.preferredHeight: 22
            Layout.preferredWidth: Math.max(22, badgeText.implicitWidth + 12)
            color: compactRoot.isMuted ? Qt.alpha(Theme.m3_onSurface, 0.16) : Theme.m3_primary

            Text {
                id: badgeText
                anchors.centerIn: parent
                text: compactRoot.totalCount > 99 ? "99+" : compactRoot.totalCount
                color: compactRoot.isMuted ? Theme.m3_onSurface : Theme.m3_onPrimary
                font.pixelSize: 11
                font.bold: true
            }
        }
    }
}