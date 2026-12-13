// UpdatesAvailableActivityRenderer.qml
// عارض نشاط "تحديثات متاحة" — مُطوَّر بفلسفة Material 3 Expressive + MaterialSymbol

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

QtObject {
    id: renderer

    property size expandedSize: Qt.size(520, 650)

    // ═══════════ الحالة المضغوطة ═══════════
    property Component compact: Component {
        RowLayout {
            id: compactRoot
            property var activity: null
            readonly property bool isChecking: activity?.meta?.isChecking ?? false

            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 12
            spacing: 8

            // ── شُوَيصة أيقونة بزاوية غير متماثلة (Expressive shape) ──
            Rectangle {
                id: iconChip
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                radius: 0
                topLeftRadius: 11
                topRightRadius: 7
                bottomLeftRadius: 7
                bottomRightRadius: 11
                color: Qt.alpha(Theme.m3_errorContainer, 0.55)

                Behavior on topLeftRadius { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                MaterialSymbol {
                    id: compactUpdateIcon
                    anchors.centerIn: parent
                    icon: compactRoot.isChecking ? "sync" : "system_update_alt"
                    size: 15
                    filled: true
                    iconWeight: 600
                    animateChange: true
                    color: Theme.m3_onErrorContainer ?? Theme.m3_error

                    RotationAnimator on rotation {
                        running: compactRoot.isChecking
                        from: 0; to: 360; duration: 1000
                        loops: Animation.Infinite
                        easing.type: Easing.Linear
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: compactRoot.activity?.title ?? ""
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            // ── شارة عدّاد مرنة: تتمدد بحركة نابضة مع تغيّر العدد ──
            Rectangle {
                id: countBadge
                readonly property int count: compactRoot.activity?.meta?.totalCount ?? 0
                Layout.preferredWidth: badgeRow.implicitWidth + 14
                Layout.preferredHeight: 20
                radius: height / 2
                color: Theme.m3_errorContainer

                Behavior on Layout.preferredWidth {
                    SpringAnimation { spring: 5; damping: 0.32 }
                }

                RowLayout {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 3

                    MaterialSymbol {
                        icon: "arrow_upward"
                        size: 11
                        iconWeight: 700
                        color: Theme.m3_onErrorContainer ?? Theme.m3_error
                    }

                    Text {
                        text: countBadge.count
                        color: Theme.m3_onErrorContainer ?? Theme.m3_error
                        font.pixelSize: 10
                        font.bold: true
                    }
                }

                // ── نبضة ارتدادية خفيفة كل مرة يتغيّر العدد ──
                SequentialAnimation {
                    id: bumpAnim
                    NumberAnimation { target: countBadge; property: "scale"; to: 1.18; duration: 110; easing.type: Easing.OutCubic }
                    NumberAnimation { target: countBadge; property: "scale"; to: 1.0; duration: 180; easing.type: Easing.OutBack }
                }
                Connections {
                    target: countBadge
                    function onCountChanged() { bumpAnim.restart() }
                }
            }
        }
    }

    // ═══════════ الحالة الموسّعة ═══════════
    property Component expanded: Component {
        Item {
            id: expandedRoot
            property var activity: null
            anchors.fill: parent

            readonly property int updateCount: expandedRoot.activity?.meta?.updateCount ?? 0
            //readonly property int aurUpdateCount: expandedRoot.activity?.meta?.aurUpdateCount ?? 0
            readonly property int aurUpdateCount: expandedRoot.activity?.meta?.aurUpdateCount ?? 0
            //readonly property int flatpakUpdateCount: expandedRoot.activity?.meta?.flatpakUpdateCount ?? 0
            readonly property int flatpakUpdateCount: expandedRoot.activity?.meta?.flatpakUpdateCount ?? 0
            readonly property var packages: expandedRoot.activity?.meta?.packages ?? []
            readonly property int totalCount: expandedRoot.activity?.meta?.totalCount ?? 0
            readonly property bool isChecking: expandedRoot.activity?.meta?.isChecking ?? false
            readonly property var controls: expandedRoot.activity?.meta?.controls ?? ({})

            // ── دخول معبِّر: ارتداد خفيف + تلاشٍ عند ظهور اللوحة ──
            opacity: 0
            scale: 0.94
            Component.onCompleted: entryAnim.start()
            SequentialAnimation {
                id: entryAnim
                ParallelAnimation {
                    NumberAnimation { target: expandedRoot; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
                    SpringAnimation { target: expandedRoot; property: "scale"; to: 1.0; spring: 4.2; damping: 0.42 }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                // ── بطاقة الهيرو: شكل غير متماثل + عدّاد كبير + كسر رقمي ──
                Rectangle {
                    id: heroCard
                    Layout.fillWidth: true
                    Layout.preferredHeight: 92
                    topLeftRadius: 28
                    topRightRadius: 16
                    bottomLeftRadius: 16
                    bottomRightRadius: 28
                    color: Qt.alpha(Theme.m3_errorContainer, 0.35)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_error, 0.14)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 14

                        ColumnLayout {
                            spacing: 0
                            Text {
                                id: heroNumber
                                text: expandedRoot.totalCount
                                font.pixelSize: 34
                                font.weight: Font.Bold
                                color: Theme.m3_error

                                // ── ارتداد معبِّر عند تغيّر العدّاد الكبير ──
                                SequentialAnimation {
                                    id: heroBump
                                    SpringAnimation { target: heroNumber; property: "scale"; to: 1.14; spring: 6; damping: 0.25 }
                                    SpringAnimation { target: heroNumber; property: "scale"; to: 1.0; spring: 5; damping: 0.4 }
                                }
                                Connections {
                                    target: heroNumber
                                    function onTextChanged() { heroBump.restart() }
                                }
                            }
                            Text {
                                text: "تحديث متاح"
                                font.pixelSize: 10
                                color: Qt.alpha(Theme.m3_onSurface, 0.55)
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            Layout.topMargin: 10
                            Layout.bottomMargin: 10
                            color: Qt.alpha(Theme.m3_outline, 0.15)
                        }

                        // تفاصيل الحزم مع أيقونات MaterialSymbol
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                spacing: 6
                                MaterialSymbol {
                                    icon: "package_2"
                                    size: 15
                                    filled: true
                                    color: Theme.m3_error
                                }
                                Text {
                                    text: expandedRoot.updateCount + " رسمية (Pacman)"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurface
                                }
                            }

                            RowLayout {
                                spacing: 6
                                visible: expandedRoot.aurUpdateCount > 0
                                MaterialSymbol {
                                    icon: "deployed_code"
                                    size: 15
                                    color: Qt.alpha(Theme.m3_error, 0.75)
                                }
                                Text {
                                    text: expandedRoot.aurUpdateCount + " من AUR"
                                    font.pixelSize: 11
                                    color: Qt.alpha(Theme.m3_onSurface, 0.75)
                                }
                            }

                            RowLayout {
                                spacing: 6
                                visible: expandedRoot.flatpakUpdateCount > 0
                                MaterialSymbol {
                                    icon: "apps"
                                    size: 15
                                    color: Qt.alpha(Theme.m3_error, 0.75)
                                }
                                Text {
                                    text: expandedRoot.flatpakUpdateCount + " من Flatpak"
                                    font.pixelSize: 11
                                    color: Qt.alpha(Theme.m3_onSurface, 0.75)
                                }
                            }
                        }

                        // ── زر تحديث سريع بشكل FAB مصغّر (دائرة كاملة، تعبيري) ──
                        Rectangle {
                            id: quickUpdateBtn
                            Layout.preferredWidth: 44
                            Layout.preferredHeight: 44
                            radius: quickMouse.pressed ? 14 : 22
                            color: Theme.m3_error
                            scale: quickMouse.pressed ? 0.88 : (quickMouse.containsMouse ? 1.05 : 1.0)

                            Behavior on radius { SpringAnimation { spring: 6.0; damping: 0.35 } }
                            Behavior on scale { SpringAnimation { spring: 6.5; damping: 0.28 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "rocket_launch"
                                size: 20
                                filled: quickMouse.containsMouse || quickMouse.pressed
                                iconWeight: 500
                                color: Theme.m3_onError ?? "white"
                            }

                            MouseArea {
                                id: quickMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: expandedRoot.controls.updateNow?.()
                            }
                        }
                    }
                }

                // ── قائمة الحزم التفصيلية (المحتوى المشترك، بلا تكرار) ──
                // ── اللوحة المشتركة: تملأ ما تبقّى من ارتفاع النشاط، وهيروها مخفي (الهيرو أعلاه) ──
                UpdatesPanelContent {
                    id: panelContent
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    showHero: false
                    fillHeight: true

                    updateCount: expandedRoot.updateCount
                    aurUpdateCount: expandedRoot.aurUpdateCount
                    flatpakUpdateCount: expandedRoot.flatpakUpdateCount
                    updatesList: expandedRoot.activity?.meta?.updatesList ?? []
                    aurUpdatesList: expandedRoot.activity?.meta?.aurUpdatesList ?? []
                    flatpakUpdatesList: expandedRoot.activity?.meta?.flatpakUpdatesList ?? []
                    packages: expandedRoot.packages
                    isChecking: expandedRoot.isChecking

                    onRefreshRequested: expandedRoot.controls.refreshNow?.()
                    onUpgradeAllRequested: expandedRoot.controls.updateNow?.()
                }
            }
        }
    }
}