// LauncherSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    property var sm: SettingsManager

    readonly property var topUsedApps: {
        const u = LauncherUsageStore.counts || {}
        return [...DesktopEntries.applications.values]
            .filter(a => (u[a.id]?.count || 0) > 0)
            .sort((a, b) => (u[b.id]?.count || 0) - (u[a.id]?.count || 0))
            .slice(0, 5)
    }

    readonly property int maxUsageCount: {
        const u = LauncherUsageStore.counts || {}
        const vals = Object.values(u).map(v => v.count || 0)
        return Math.max(1, ...vals)
    }

    readonly property string activeSortLabel: {
        if (sm.launcherSortMode === "alpha") return Translations.t("launcher_sort_alpha")
        if (sm.launcherSortMode === "usage") return Translations.t("launcher_sort_usage")
        return Translations.t("launcher_sort_recent")
    }

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar
            policy: ScrollBar.AsNeeded
            width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: mainCol
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // =================================================================
            // 1) استوديو المعاينة الحية للانشر (Live Interactive Preview)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("launcher_title")
                cardSubtitle: Translations.t("launcher_app_launcher")
                cardIcon: sm.launcherIsGridView ? "grid_view" : "view_list"
                cardBadge: sm.launcherIsGridView ? "Grid" : "List"
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ─── شريط الشارات السريعة للحالة الحالية ───
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 6

                    Repeater {
                        model: {
                            var badges = [
                                { icon: sm.launcherIsGridView ? "grid_view" : "view_list", label: sm.launcherIsGridView ? "Grid" : "List", color: Theme.m3_primary },
                            ]
                            if (sm.launcherIsGridView)
                                badges.push({ icon: "view_column", label: sm.launcherColumnCount + " " + Translations.t("launcher_columns_suffix"), color: Theme.m3_secondary })
                            badges.push({ icon: "sort", label: root.activeSortLabel, color: Theme.m3_tertiary })
                            badges.push({ icon: "rounded_corner", label: sm.launcherRadius + "px", color: Theme.m3_primary })
                            badges.push({ icon: "opacity", label: Math.round(sm.launcherOpacity * 100) + "%", color: Theme.m3_secondary })
                            return badges
                        }
                        delegate: Rectangle {
                            required property var modelData
                            height: 26
                            implicitWidth: badgeRow.implicitWidth + 16
                            radius: 13
                            color: Qt.alpha(modelData.color, 0.14)
                            border.color: Qt.alpha(modelData.color, 0.28)
                            border.width: 1

                            RowLayout {
                                id: badgeRow
                                anchors.centerIn: parent
                                spacing: 5

                                MaterialSymbol {
                                    icon: modelData.icon
                                    size: 13
                                    filled: true
                                    color: modelData.color
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: modelData.color
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                // ─── نافذة معاينة حية تحاكي اللانشر الفعلي ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 184
                    radius: 22
                    clip: true

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.45) }
                        GradientStop { position: 0.5; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.45) }
                    }
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    // هالات ضوئية خلف نافذة اللانشر لإظهار تأثير الشفافية
                    Rectangle {
                        width: 160; height: 160; radius: 80
                        x: 24; y: -30
                        color: Qt.alpha(Theme.m3_primary, 0.32)
                    }
                    Rectangle {
                        width: 140; height: 140; radius: 70
                        anchors.right: parent.right
                        anchors.rightMargin: 30
                        y: 50
                        color: Qt.alpha(Theme.m3_tertiary, 0.32)
                    }

                    // مجسم نافذة اللانشر التفاعلية
                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 36, 420)
                        height: 152
                        radius: Math.min(sm.launcherRadius, 36)
                        clip: true
                        color: {
                            const c = Theme.m3_surfaceContainerLow
                            return Qt.rgba(c.r, c.g, c.b, sm.launcherOpacity)
                        }
                        border.color: Qt.alpha(Theme.m3_primary, 0.4)
                        border.width: 1.5

                        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on color  { ColorAnimation  { duration: 200 } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            // شريط البحث المصغر داخل المعاينة
                            Rectangle {
                                Layout.fillWidth: true
                                height: 30
                                radius: 15
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.8)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 6

                                    MaterialSymbol {
                                        icon: "search"
                                        size: 14
                                        color: Theme.m3_primary
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: Translations.t("launcher_title") + "..."
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                        color: Theme.m3_onSurfaceVariant
                                    }

                                    Rectangle {
                                        height: 18
                                        implicitWidth: sortChipPrev.implicitWidth + 10
                                        radius: 9
                                        color: Qt.alpha(Theme.m3_primary, 0.16)
                                        Text {
                                            id: sortChipPrev
                                            anchors.centerIn: parent
                                            text: root.activeSortLabel
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: Theme.m3_primary
                                        }
                                    }
                                }
                            }

                            // محاكاة شبكة أو قائمة التطبيقات
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                // وضع الشبكة (Grid)
                                GridLayout {
                                    anchors.fill: parent
                                    visible: sm.launcherIsGridView
                                    columns: Math.min(sm.launcherColumnCount, 8)
                                    columnSpacing: 6
                                    rowSpacing: 6

                                    Repeater {
                                        model: Math.min(sm.launcherColumnCount * 2, 16)
                                        delegate: Rectangle {
                                            required property int index
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            radius: 10
                                            color: index === 0
                                                ? Qt.alpha(Theme.m3_primaryContainer, 0.85)
                                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)
                                            border.color: index === 0 ? Qt.alpha(Theme.m3_primary, 0.45) : "transparent"
                                            border.width: 1

                                            ColumnLayout {
                                                anchors.centerIn: parent
                                                spacing: 3
                                                Rectangle {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    readonly property int iconDim: 14 + sm.launcherIconSize * 2
                                                    width: iconDim
                                                    height: iconDim
                                                    radius: Math.round(iconDim * 0.35)
                                                    color: index % 3 === 0 ? Theme.m3_primary : (index % 3 === 1 ? Theme.m3_secondary : Theme.m3_tertiary)
                                                    opacity: index === 0 ? 1.0 : 0.75
                                                }
                                                Rectangle {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    width: 22; height: 4; radius: 2
                                                    color: Theme.m3_onSurface
                                                    opacity: 0.35
                                                }
                                            }
                                        }
                                    }
                                }

                                // وضع القائمة (List)
                                ColumnLayout {
                                    anchors.fill: parent
                                    visible: !sm.launcherIsGridView
                                    spacing: 5

                                    Repeater {
                                        model: 3
                                        delegate: Rectangle {
                                            required property int index
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            radius: 10
                                            color: index === 0
                                                ? Qt.alpha(Theme.m3_primaryContainer, 0.85)
                                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)
                                            border.color: index === 0 ? Qt.alpha(Theme.m3_primary, 0.45) : "transparent"
                                            border.width: 1

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 8
                                                spacing: 8

                                                Rectangle {
                                                    readonly property int iconDim: 14 + sm.launcherIconSize * 2
                                                    width: iconDim; height: iconDim
                                                    radius: Math.round(iconDim * 0.35)
                                                    color: index === 0 ? Theme.m3_primary : (index === 1 ? Theme.m3_secondary : Theme.m3_tertiary)
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 3
                                                    Rectangle { width: 76; height: 5; radius: 2.5; color: Theme.m3_onSurface; opacity: 0.55 }
                                                    Rectangle {
                                                        visible: sm.launcherShowAppDesc
                                                        width: 120; height: 3.5; radius: 1.75
                                                        color: Theme.m3_onSurfaceVariant; opacity: 0.35
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 2) مظهر النافذة والشفافية (Window Appearance & Shape)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("launcher_section_appearance")
                cardIcon: "palette"
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ─── انحناء الزوايا (Corner Radius) ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 74
                    radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "rounded_corner"
                                size: 20
                                filled: true
                                color: Theme.m3_primary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: Translations.t("launcher_corner_radius")
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                    Layout.fillWidth: true
                                }

                                // مؤشر بصري حي لشكل الزاوية
                                Rectangle {
                                    width: 22; height: 22
                                    radius: (sm.launcherRadius / 40) * 11
                                    color: Qt.alpha(Theme.m3_primary, 0.15)
                                    border.color: Theme.m3_primary
                                    border.width: 2
                                    Behavior on radius { NumberAnimation { duration: 180 } }
                                }

                                Rectangle {
                                    height: 24
                                    implicitWidth: _rVal.implicitWidth + 14
                                    radius: 12
                                    color: Theme.m3_primaryContainer
                                    Text {
                                        id: _rVal
                                        anchors.centerIn: parent
                                        text: sm.launcherRadius + "px"
                                        font.pixelSize: 11
                                        font.weight: Font.Black
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                from: 0; to: 40; value: sm.launcherRadius
                                scrollEnabled: false; stepMode: true; stepCount: 11; size: "s"
                                toolTipText: sm.launcherRadius + "px"
                                onUserMoved: (v) => sm.launcherRadius = Math.round(v)
                            }
                        }
                    }
                }

                // ─── شفافية الخلفية (Background Opacity) ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 74
                    radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "opacity"
                                size: 20
                                filled: true
                                color: Theme.m3_primary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: Translations.t("launcher_bg_opacity")
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    height: 24
                                    implicitWidth: _opVal.implicitWidth + 14
                                    radius: 12
                                    color: Theme.m3_primaryContainer
                                    Text {
                                        id: _opVal
                                        anchors.centerIn: parent
                                        text: Math.round(sm.launcherOpacity * 100) + "%"
                                        font.pixelSize: 11
                                        font.weight: Font.Black
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                from: 10; to: 100; value: Math.round(sm.launcherOpacity * 100)
                                scrollEnabled: false; size: "s"
                                toolTipText: Math.round(sm.launcherOpacity * 100) + "%"
                                onUserMoved: (v) => sm.launcherOpacity = Math.round(v) / 100
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) وضع العرض والتخطيط (View Mode & Layout)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("launcher_section_view")
                cardIcon: "dashboard_customize"
                accentColor: Theme.m3_secondary
                contentSpacing: 10

                // ─── مبدل الشبكة / القائمة (Expressive Segmented Pill) ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 68
                    radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_secondary, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: sm.launcherIsGridView ? "grid_view" : "view_list"
                                size: 20
                                filled: true
                                color: Theme.m3_secondary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: Translations.t("launcher_view_mode")
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }
                            Text {
                                text: Translations.t("launcher_view_mode_desc")
                                font.pixelSize: 11
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // كبسولة التبديل المنزلقة
                        Rectangle {
                            id: viewTogglePill
                            Layout.preferredWidth: 164
                            Layout.preferredHeight: 40
                            radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: 1

                            Rectangle {
                                width: (parent.width - 8) / 2
                                height: parent.height - 6
                                radius: 17
                                color: Theme.m3_secondaryContainer
                                border.color: Qt.alpha(Theme.m3_secondary, 0.4)
                                border.width: 1
                                x: sm.launcherIsGridView ? 3 : (parent.width - width - 3)
                                anchors.verticalCenter: parent.verticalCenter
                                Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 0.45 } }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 2

                                Repeater {
                                    model: [
                                        { icon: "grid_view", label: "Grid", grid: true },
                                        { icon: "view_list", label: "List", grid: false }
                                    ]
                                    delegate: Item {
                                        required property var modelData
                                        readonly property bool active: sm.launcherIsGridView === modelData.grid
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 5
                                            MaterialSymbol {
                                                icon: modelData.icon
                                                size: 15
                                                filled: active
                                                iconWeight: active ? 600 : 400
                                                color: active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                            }
                                            Text {
                                                text: modelData.label
                                                font.pixelSize: 12
                                                font.weight: active ? Font.Black : Font.DemiBold
                                                color: active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: sm.launcherIsGridView = modelData.grid
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ─── عدد الأعمدة (Column Count Stepper) ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 68
                    radius: 20
                    opacity: sm.launcherIsGridView ? 1.0 : 0.42
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_secondary, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "view_column"
                                size: 20
                                filled: true
                                color: Theme.m3_secondary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: Translations.t("launcher_column_count")
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }
                            Text {
                                text: Translations.t("launcher_column_count_desc")
                                font.pixelSize: 11
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        RowLayout {
                            spacing: 6

                            Rectangle {
                                width: 38; height: 38
                                radius: _decCol.containsPress ? 11 : 19
                                scale: _decCol.containsPress ? 0.90 : 1.0
                                color: _decCol.containsMouse && sm.launcherColumnCount > 2
                                    ? Theme.m3_secondaryContainer
                                    : Qt.alpha(Theme.m3_onSurface, 0.08)
                                opacity: sm.launcherColumnCount <= 2 ? 0.35 : 1.0

                                Behavior on color   { ColorAnimation  { duration: 150 } }
                                Behavior on radius  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale   { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "remove"
                                    size: 18
                                    iconWeight: 600
                                    color: _decCol.containsMouse && sm.launcherColumnCount > 2 ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                }

                                MouseArea {
                                    id: _decCol
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: sm.launcherColumnCount > 2 && sm.launcherIsGridView
                                    onClicked: sm.launcherColumnCount--
                                }
                            }

                            Rectangle {
                                width: 52; height: 38; radius: 14
                                color: Theme.m3_secondaryContainer
                                border.color: Qt.alpha(Theme.m3_secondary, 0.35)
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: sm.launcherColumnCount
                                    font.pixelSize: 15
                                    font.weight: Font.Black
                                    color: Theme.m3_onSecondaryContainer
                                }
                            }

                            Rectangle {
                                width: 38; height: 38
                                radius: _incCol.containsPress ? 11 : 19
                                scale: _incCol.containsPress ? 0.90 : 1.0
                                color: _incCol.containsMouse && sm.launcherColumnCount < 8
                                    ? Theme.m3_secondaryContainer
                                    : Qt.alpha(Theme.m3_onSurface, 0.08)
                                opacity: sm.launcherColumnCount >= 8 ? 0.35 : 1.0

                                Behavior on color   { ColorAnimation  { duration: 150 } }
                                Behavior on radius  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale   { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "add"
                                    size: 18
                                    iconWeight: 600
                                    color: _incCol.containsMouse && sm.launcherColumnCount < 8 ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                }

                                MouseArea {
                                    id: _incCol
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: sm.launcherColumnCount < 8 && sm.launcherIsGridView
                                    onClicked: sm.launcherColumnCount++
                                }
                            }
                        }
                    }
                }

                OptionsOption {
                    title: Translations.t("launcher_icon_size"); icon: "󰺵"
                    options: [
                        Translations.t("size_xs"),
                        Translations.t("size_s"),
                        Translations.t("size_m"),
                        Translations.t("size_l")
                    ]
                    values:  ["0", "1", "2", "3"]
                    current: String(sm.launcherIconSize)
                    onPicked: function(v) { sm.launcherIconSize = parseInt(v) }
                }

                SwitchOption {
                    title: Translations.t("launcher_show_app_desc")
                    description: Translations.t("launcher_show_app_desc_desc")
                    icon: "󰉼"
                    checked: sm.launcherShowAppDesc
                    opacity: !sm.launcherIsGridView ? 1.0 : 0.42
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    onToggled: function(v) { sm.launcherShowAppDesc = v }
                }

                SwitchOption {
                    title: Translations.t("launcher_animations")
                    description: Translations.t("launcher_animations_desc")
                    icon: "󰐠"
                    checked: sm.launcherAnimationsEnabled
                    onToggled: function(v) { sm.launcherAnimationsEnabled = v }
                }
            }

            // =================================================================
            // 4) ترتيب التطبيقات (Sorting Strategy)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("launcher_section_sort")
                cardIcon: "sort"
                cardBadge: root.activeSortLabel
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                Repeater {
                    model: [
                        { val: "alpha",  icon: "sort_by_alpha", labelKey: "launcher_sort_alpha",  descKey: "launcher_sort_alpha_desc"  },
                        { val: "usage",  icon: "trending_up",   labelKey: "launcher_sort_usage",  descKey: "launcher_sort_usage_desc"  },
                        { val: "recent", icon: "history",       labelKey: "launcher_sort_recent", descKey: "launcher_sort_recent_desc" },
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        height: 66
                        radius: _srM.containsPress ? 14 : 20
                        readonly property bool _on: sm.launcherSortMode === modelData.val

                        color: _on
                            ? Qt.alpha(Theme.m3_secondaryContainer, 0.78)
                            : (_srM.containsMouse
                                ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45))
                        border.color: _on ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                        border.width: _on ? 1.5 : 1
                        scale: _srM.containsPress ? 0.98 : 1.0

                        Behavior on color        { ColorAnimation  { duration: 180 } }
                        Behavior on border.color { ColorAnimation  { duration: 180 } }
                        Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 16
                            spacing: 14

                            Rectangle {
                                width: 42; height: 42; radius: 14
                                color: _on ? Theme.m3_secondary : Qt.alpha(Theme.m3_onSurface, 0.08)
                                Behavior on color { ColorAnimation { duration: 180 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: modelData.icon
                                    size: 20
                                    filled: _on
                                    iconWeight: _on ? 600 : 400
                                    color: _on ? Theme.m3_onSecondary : Theme.m3_onSurfaceVariant
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: Translations.t(modelData.labelKey)
                                    font.pixelSize: 13
                                    font.weight: _on ? Font.Black : Font.Bold
                                    color: _on ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                }

                                Text {
                                    text: Translations.t(modelData.descKey)
                                    font.pixelSize: 11
                                    color: _on ? Qt.alpha(Theme.m3_onSecondaryContainer, 0.8) : Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            // مؤشر اختيار تعبيري
                            Rectangle {
                                width: 24; height: 24; radius: 12
                                color: _on ? Theme.m3_secondary : "transparent"
                                border.color: _on ? Theme.m3_secondary : Qt.alpha(Theme.m3_outline, 0.5)
                                border.width: 2
                                Behavior on color { ColorAnimation { duration: 180 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "check"
                                    size: 14
                                    iconWeight: 700
                                    color: Theme.m3_onSecondary
                                    visible: _on
                                }
                            }
                        }

                        MouseArea {
                            id: _srM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: sm.launcherSortMode = modelData.val
                        }
                    }
                }
            }

            // =================================================================
            // 5) قسم الأكثر استخداماً (Frequent Apps)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("launcher_section_frequent")
                cardIcon: "auto_awesome"
                cardBadge: sm.launcherShowFrequent ? String(sm.launcherMaxFrequent) : "OFF"
                accentColor: Theme.m3_tertiary
                contentSpacing: 10

                // بطاقة تفعيل قسم الأكثر استخداماً
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 70
                    radius: 20
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0.0
                            color: sm.launcherShowFrequent
                                ? Qt.alpha(Theme.m3_tertiaryContainer, 0.78)
                                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }
                        GradientStop {
                            position: 1.0
                            color: sm.launcherShowFrequent
                                ? Qt.alpha(Theme.m3_secondaryContainer, 0.5)
                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.4)
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }
                    }
                    border.color: sm.launcherShowFrequent
                        ? Qt.alpha(Theme.m3_tertiary, 0.42)
                        : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 16
                        spacing: 12

                        Rectangle {
                            width: 42; height: 42; radius: 14
                            color: sm.launcherShowFrequent ? Theme.m3_tertiary : Qt.alpha(Theme.m3_onSurface, 0.08)
                            Behavior on color { ColorAnimation { duration: 250 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: sm.launcherShowFrequent ? "local_fire_department" : "whatshot"
                                size: 22
                                filled: sm.launcherShowFrequent
                                color: sm.launcherShowFrequent ? Theme.m3_onTertiary : Theme.m3_onSurfaceVariant
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: sm.launcherShowFrequent
                                    ? Translations.t("launcher_frequent_enabled")
                                    : Translations.t("launcher_frequent_disabled")
                                font.pixelSize: 14
                                font.weight: Font.Black
                                color: sm.launcherShowFrequent ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                            }

                            Text {
                                text: sm.launcherShowFrequent
                                    ? Translations.t("launcher_frequent_shows") + " " + sm.launcherMaxFrequent + " " + Translations.t("launcher_frequent_apps")
                                    : Translations.t("launcher_frequent_hint")
                                font.pixelSize: 11
                                color: sm.launcherShowFrequent ? Qt.alpha(Theme.m3_onTertiaryContainer, 0.8) : Theme.m3_onSurfaceVariant
                            }
                        }

                        // مفتاح M3 Expressive
                        Rectangle {
                            width: 54; height: 30; radius: 15
                            color: sm.launcherShowFrequent ? Theme.m3_tertiary : Qt.alpha(Theme.m3_onSurface, 0.16)
                            border.color: sm.launcherShowFrequent ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outline, 0.35)
                            border.width: 1.5
                            Behavior on color { ColorAnimation { duration: 250 } }

                            Rectangle {
                                width: sm.launcherShowFrequent ? 22 : 18
                                height: width
                                radius: width / 2
                                color: sm.launcherShowFrequent ? Theme.m3_onTertiary : Theme.m3_outline
                                anchors.verticalCenter: parent.verticalCenter
                                x: sm.launcherShowFrequent ? parent.width - width - 4 : 5

                                Behavior on x      { SpringAnimation { spring: 5.5; damping: 0.7; epsilon: 0.001 } }
                                Behavior on width  { NumberAnimation { duration: 180 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "check"
                                    size: 13
                                    iconWeight: 700
                                    color: Theme.m3_tertiary
                                    visible: sm.launcherShowFrequent
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: sm.launcherShowFrequent = !sm.launcherShowFrequent
                            }
                        }
                    }
                }

                // الحد الأقصى للتطبيقات الأكثر استخداماً
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 68
                    radius: 20
                    opacity: sm.launcherShowFrequent ? 1.0 : 0.42
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_tertiary, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "apps"
                                size: 20
                                filled: true
                                color: Theme.m3_tertiary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: Translations.t("launcher_max_frequent")
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }
                            Text {
                                text: Translations.t("launcher_max_frequent_desc")
                                font.pixelSize: 11
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        RowLayout {
                            spacing: 6

                            Rectangle {
                                width: 38; height: 38
                                radius: _decFreq.containsPress ? 11 : 19
                                scale: _decFreq.containsPress ? 0.90 : 1.0
                                color: _decFreq.containsMouse && sm.launcherMaxFrequent > 3
                                    ? Theme.m3_tertiaryContainer
                                    : Qt.alpha(Theme.m3_onSurface, 0.08)
                                opacity: sm.launcherMaxFrequent <= 3 ? 0.35 : 1.0

                                Behavior on color   { ColorAnimation  { duration: 150 } }
                                Behavior on radius  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale   { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "remove"
                                    size: 18
                                    iconWeight: 600
                                    color: _decFreq.containsMouse && sm.launcherMaxFrequent > 3 ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                                }

                                MouseArea {
                                    id: _decFreq
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: sm.launcherMaxFrequent > 3 && sm.launcherShowFrequent
                                    onClicked: sm.launcherMaxFrequent--
                                }
                            }

                            Rectangle {
                                width: 52; height: 38; radius: 14
                                color: Theme.m3_tertiaryContainer
                                border.color: Qt.alpha(Theme.m3_tertiary, 0.35)
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: sm.launcherMaxFrequent
                                    font.pixelSize: 15
                                    font.weight: Font.Black
                                    color: Theme.m3_onTertiaryContainer
                                }
                            }

                            Rectangle {
                                width: 38; height: 38
                                radius: _incFreq.containsPress ? 11 : 19
                                scale: _incFreq.containsPress ? 0.90 : 1.0
                                color: _incFreq.containsMouse && sm.launcherMaxFrequent < 12
                                    ? Theme.m3_tertiaryContainer
                                    : Qt.alpha(Theme.m3_onSurface, 0.08)
                                opacity: sm.launcherMaxFrequent >= 12 ? 0.35 : 1.0

                                Behavior on color   { ColorAnimation  { duration: 150 } }
                                Behavior on radius  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale   { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "add"
                                    size: 18
                                    iconWeight: 600
                                    color: _incFreq.containsMouse && sm.launcherMaxFrequent < 12 ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                                }

                                MouseArea {
                                    id: _incFreq
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: sm.launcherMaxFrequent < 12 && sm.launcherShowFrequent
                                    onClicked: sm.launcherMaxFrequent++
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: Translations.t("launcher_show_usage_badge")
                    description: Translations.t("launcher_show_usage_badge_desc")
                    icon: "󰔅"
                    checked: sm.launcherShowUsageBadge
                    onToggled: function(v) { sm.launcherShowUsageBadge = v }
                }
            }

            // =================================================================
            // 6) إحصائيات الاستخدام (Usage Analytics Leaderboard)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("launcher_section_stats")
                cardIcon: "bar_chart"
                cardBadge: root.topUsedApps.length > 0 ? "Top " + root.topUsedApps.length : ""
                accentColor: Theme.m3_primary
                collapsible: true
                contentSpacing: 8

                Repeater {
                    model: root.topUsedApps
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property int _cnt: LauncherUsageStore.counts[modelData.id]?.count || 0

                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        height: 60
                        radius: 18
                        color: index === 0
                            ? Qt.alpha(Theme.m3_primaryContainer, 0.36)
                            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: index === 0
                            ? Qt.alpha(Theme.m3_primary, 0.35)
                            : Qt.alpha(Theme.m3_outlineVariant, 0.22)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 14
                            spacing: 12

                            // شارة المركز
                            Rectangle {
                                width: 30; height: 30; radius: 11
                                color: index === 0 ? Theme.m3_primary
                                     : (index === 1 ? Theme.m3_secondary
                                     : (index === 2 ? Theme.m3_tertiary : Qt.alpha(Theme.m3_onSurface, 0.08)))

                                Text {
                                    anchors.centerIn: parent
                                    text: "#" + (index + 1)
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: index === 0 ? Theme.m3_onPrimary
                                         : (index === 1 ? Theme.m3_onSecondary
                                         : (index === 2 ? Theme.m3_onTertiary : Theme.m3_onSurfaceVariant))
                                }
                            }

                            // أيقونة التطبيق
                            Rectangle {
                                width: 40; height: 40; radius: 13
                                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                IconImage {
                                    anchors.centerIn: parent
                                    width: 26; height: 26
                                    source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                                }
                            }

                            // اسم التطبيق وشريط التقدم
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 5

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name || "—"
                                        font.pixelSize: 13
                                        font.weight: index === 0 ? Font.Black : Font.Bold
                                        color: Theme.m3_onSurface
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: _cnt + "×"
                                        font.pixelSize: 11
                                        font.weight: Font.Black
                                        color: index === 0 ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 5
                                    radius: 2.5
                                    color: Qt.alpha(Theme.m3_onSurface, 0.1)

                                    Rectangle {
                                        width: Math.max(8, parent.width * (_cnt / root.maxUsageCount))
                                        height: parent.height
                                        radius: parent.radius
                                        color: index === 0 ? Theme.m3_primary
                                             : (index === 1 ? Theme.m3_secondary : Theme.m3_tertiary)
                                        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                        }
                    }
                }

                // حالة الفراغ
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 84
                    radius: 18
                    visible: root.topUsedApps.length === 0
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.32)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.22)
                    border.width: 1

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignHCenter
                            icon: "bar_chart"
                            size: 24
                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Translations.t("launcher_stats_empty")
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.m3_onSurfaceVariant
                        }
                    }
                }

                // زر مسح الإحصائيات
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    Layout.topMargin: 4
                    height: 46
                    radius: _clearM.containsPress ? 12 : 23
                    scale: _clearM.containsPress ? 0.97 : 1.0
                    visible: root.topUsedApps.length > 0
                    color: _clearM.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.12)
                    border.color: Qt.alpha(Theme.m3_error, 0.35)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 160 } }
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        MaterialSymbol {
                            icon: "delete_sweep"
                            size: 18
                            color: _clearM.containsMouse ? Theme.m3_onError : Theme.m3_error
                        }

                        Text {
                            text: Translations.t("launcher_clear_stats")
                            font.pixelSize: 13
                            font.weight: Font.Black
                            color: _clearM.containsMouse ? Theme.m3_onError : Theme.m3_error
                        }
                    }

                    MouseArea {
                        id: _clearM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: LauncherUsageStore.clearAll()
                    }
                }
            }

            Item { height: 24 }
        }
    }
}