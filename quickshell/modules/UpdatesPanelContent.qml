// UpdatesPanelContent.qml
// ── المحتوى المشترك لعرض "التحديثات المتاحة" — Material 3 Expressive ──
// تبويبات ديناميكية عبر VerticalOptions: "الكل" + تبويب لكل مستودع يحوي تحديثات

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.services
import qs.themes 1.0
import qs.modules

ColumnLayout {
    id: content

    // ── واجهة التوافق القديمة (لا تحتاج الحاويات لأي تعديل) ──
    property int updateCount: 0
    property int aurUpdateCount: 0
    property int flatpakUpdateCount: 0
    property var updatesList: []
    property var aurUpdatesList: []
    property var flatpakUpdatesList: []

    // ── الأفضل: قائمة موحّدة [{ name, oldVer, newVer, repo, size }] (UpdatesService.allUpdatesList) ──
    property var packages: []

    property bool isChecking: false
    property bool showCloseButton: false

    // ── خيارات التضمين داخل النشاط الموسّع ──
    property bool showHero: true          // إخفاء بطاقة الهيرو عندما تعرض الحاوية ملخصها
    property bool fillHeight: false       // تملأ القائمة الارتفاع المتاح بدل السقف الثابت
    property real maxListHeight: 280

    signal refreshRequested()
    signal upgradeAllRequested()
    signal closeRequested()

    spacing: 10

    // ═══════════ البيانات المشتقة ═══════════
    property string currentRepo: "all"

    readonly property var allPackages: {
        if (packages && packages.length > 0) return packages
        const out = []
        ;(updatesList || []).forEach(p => out.push(Object.assign({}, p, { repo: "pacman" })))
        ;(aurUpdatesList || []).forEach(p => out.push(Object.assign({}, p, { repo: "aur" })))
        ;(flatpakUpdatesList || []).forEach(p => out.push(Object.assign({}, p, { repo: "flatpak" })))
        return out
    }

    readonly property int totalCount: allPackages.length

    readonly property var repoCounts: {
        const m = {}
        allPackages.forEach(p => { const r = p.repo ?? "pacman"; m[r] = (m[r] || 0) + 1 })
        return m
    }

    readonly property var repoKeys: {
        const order = ["pacman", "core", "extra", "multilib", "aur", "flatpak"]
        const present = Object.keys(repoCounts)
        const known = order.filter(r => present.indexOf(r) !== -1)
        const others = present.filter(r => order.indexOf(r) === -1).sort()
        return known.concat(others)
    }

    readonly property var tabKeys: ["all"].concat(repoKeys)

    // لو اختفى المستودع المحدّد (بعد تحديث/فحص) نعود إلى "الكل"
    readonly property string activeRepo: tabKeys.indexOf(currentRepo) !== -1 ? currentRepo : "all"

    readonly property var filteredPackages: activeRepo === "all"
        ? allPackages
        : allPackages.filter(p => (p.repo ?? "pacman") === activeRepo)

    readonly property string summaryText: isChecking
        ? "جاري فحص التحديثات..."
        : repoKeys.map(k => meta(k).label + " " + repoCounts[k]).join("  ·  ")

    // ── مصفوفات خيارات VerticalOptions (بنفس ترتيب tabKeys) ──
    readonly property var tabLabels:  tabKeys.map(k => meta(k).label)
    readonly property var tabIcons:   tabKeys.map(k => meta(k).icon)
    readonly property var tabColors:  tabKeys.map(k => meta(k).accent)
    readonly property var tabBadges:  tabKeys.map(k => countFor(k))

    // ── هوية كل مستودع: تسمية + أيقونة + ألوان ──
    function meta(repo) {
        switch (repo) {
        case "all":
            return { label: "الكل", icon: "all_inclusive", accent: Theme.m3_primary,
                     bg: Theme.m3_primaryContainer, fg: Theme.m3_onPrimaryContainer }
        case "pacman":
            return { label: "Pacman", icon: "package_2", accent: Theme.m3_secondary,
                     bg: Theme.m3_secondaryContainer, fg: Theme.m3_onSecondaryContainer }
        case "core":
            return { label: "Core", icon: "memory", accent: Theme.m3_secondary,
                     bg: Theme.m3_secondaryContainer, fg: Theme.m3_onSecondaryContainer }
        case "extra":
            return { label: "Extra", icon: "extension", accent: Theme.m3_secondary,
                     bg: Theme.m3_secondaryContainer, fg: Theme.m3_onSecondaryContainer }
        case "multilib":
            return { label: "Multilib", icon: "layers", accent: Theme.m3_primary,
                     bg: Theme.m3_primaryContainer, fg: Theme.m3_onPrimaryContainer }
        case "aur":
            return { label: "AUR", icon: "deployed_code", accent: Theme.m3_tertiary,
                     bg: Theme.m3_tertiaryContainer, fg: Theme.m3_onTertiaryContainer }
        case "flatpak":
            return { label: "Flatpak", icon: "apps", accent: Theme.m3_primary,
                     bg: Qt.alpha(Theme.m3_primary, 0.2), fg: Theme.m3_primary }
        default:
            return { label: repo.charAt(0).toUpperCase() + repo.slice(1), icon: "inventory_2",
                     accent: Theme.m3_onSurfaceVariant,
                     bg: Theme.m3_surfaceContainerHighest, fg: Theme.m3_onSurfaceVariant }
        }
    }

    function countFor(key) {
        return key === "all" ? totalCount : (repoCounts[key] || 0)
    }

    // ═══════════ بطاقة الهيرو ═══════════
    Rectangle {
        id: hero
        visible: content.showHero
        Layout.fillWidth: true
        implicitHeight: 76
        topLeftRadius: 28
        topRightRadius: 14
        bottomLeftRadius: 14
        bottomRightRadius: 28
        color: Qt.alpha(Theme.m3_primaryContainer, 0.55)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 12
            spacing: 12

            // ── شارة العدّاد: تتحول من مربع مستدير إلى دائرة أثناء الفحص ──
            Rectangle {
                id: countChip
                Layout.preferredWidth: 52
                Layout.preferredHeight: 52
                radius: content.isChecking ? 26 : 18
                color: Theme.m3_primary
                Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.4; epsilon: 0.1 } }

                Text {
                    id: countTxt
                    anchors.centerIn: parent
                    visible: !content.isChecking
                    text: content.totalCount
                    font.pixelSize: 22
                    font.weight: Font.Black
                    color: Theme.m3_onPrimary
                    onTextChanged: countBump.restart()

                    SequentialAnimation {
                        id: countBump
                        NumberAnimation { target: countTxt; property: "scale"; to: 1.25; duration: 120; easing.type: Easing.OutCubic }
                        SpringAnimation { target: countTxt; property: "scale"; to: 1.0; spring: 5; damping: 0.35 }
                    }
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: content.isChecking
                    icon: "sync"
                    size: 26
                    color: Theme.m3_onPrimary

                    RotationAnimator on rotation {
                        running: content.isChecking
                        from: 0; to: 360; duration: 900
                        loops: Animation.Infinite
                        easing.type: Easing.Linear
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: content.totalCount > 0 || content.isChecking
                          ? "التحديثات المتاحة" : "النظام محدّث"
                    font.pixelSize: 14
                    font.weight: Font.Black
                    color: Theme.m3_onPrimaryContainer
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: content.summaryText
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.7)
                    elide: Text.ElideRight
                }
            }

            M3Button {
                visible: content.totalCount > 0
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                shape: "round"
                variant: "filled"
                icon: "upgrade"
                iconSize: 19
                tooltip: "تحديث الكل"
                tooltipBelow: true
                onClicked: content.upgradeAllRequested()
            }

            M3Button {
                id: refreshHeroBtn
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                shape: "round"
                variant: "subtle"
                restBgOverride: Qt.alpha(Theme.m3_onPrimaryContainer, 0.08)
                restFgOverride: Theme.m3_onPrimaryContainer
                icon: "sync"
                iconSize: 19
                tooltip: "إعادة الفحص"
                tooltipBelow: true
                onClicked: content.refreshRequested()

                RotationAnimator on iconRotation {
                    running: content.isChecking
                    from: 0; to: 360; duration: 800
                    loops: Animation.Infinite
                    easing.type: Easing.Linear
                    onStopped: refreshHeroBtn.iconRotation = 0
                }
            }

            M3Button {
                visible: content.showCloseButton
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                shape: "round"
                variant: "subtle"
                restBgOverride: Qt.alpha(Theme.m3_onPrimaryContainer, 0.08)
                restFgOverride: Theme.m3_onPrimaryContainer
                icon: "close"
                iconSize: 19
                onClicked: content.closeRequested()
            }
        }
    }

    // ═══════════ التبويبات (VerticalOptions داخل غلاف بارتفاع ثابت) ═══════════
    // الغلاف يمنع الـ Layout من إعادة ضبط height الذي يديره VerticalOptions بنفسه
    Item {
        id: tabsHost
        visible: content.totalCount > 0
        Layout.fillWidth: true
        Layout.preferredHeight: visible ? repoTabs.height : 0

        VerticalOptions {
            id: repoTabs
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top

            options: content.tabLabels
            values:  content.tabKeys
            icons:   content.tabIcons
            //colors:  content.tabColors
            badges:  content.tabBadges
            current: content.activeRepo

            pillHeight: 40
            iconSize: 17
            //pillColor: Theme.m3_surfaceContainer
            //pillHoverColor: Theme.m3_surfaceContainerHighest
            //textColor: Theme.m3_onSurfaceVariant

            onPicked: function(value) { content.currentRepo = value }
        }
    }

    // ═══════════ قائمة الحزم ═══════════
    PackageList {
        id: mainList
        visible: content.filteredPackages.length > 0
        pkgModel: content.filteredPackages
        showRepo: content.activeRepo === "all"
        Layout.fillHeight: content.fillHeight
        Layout.minimumHeight: content.fillHeight ? 120 : 0
    }

    // ═══════════ الحالة الفارغة ═══════════
    ColumnLayout {
        visible: content.totalCount === 0
        Layout.fillWidth: true
        Layout.topMargin: 18
        Layout.bottomMargin: 18
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 80
            Layout.preferredHeight: 80

            Rectangle {
                anchors.centerIn: parent
                width: 80; height: 80
                radius: content.isChecking ? 40 : 28
                color: Qt.alpha(content.isChecking ? Theme.m3_primaryContainer : Theme.m3_tertiaryContainer, 0.45)
                Behavior on radius { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.1 } }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 56; height: 56
                radius: content.isChecking ? 28 : 20
                color: content.isChecking ? Theme.m3_primaryContainer : Theme.m3_tertiaryContainer
                Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.4; epsilon: 0.1 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: content.isChecking ? "sync" : "check_circle"
                    size: 30
                    filled: !content.isChecking
                    animateChange: true
                    color: content.isChecking ? Theme.m3_onPrimaryContainer : Theme.m3_onTertiaryContainer

                    RotationAnimator on rotation {
                        running: content.isChecking
                        from: 0; to: 360; duration: 900
                        loops: Animation.Infinite
                        easing.type: Easing.Linear
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: content.isChecking ? "جاري فحص التحديثات..." : "النظام محدّث بالكامل"
            font.pixelSize: 13
            font.weight: Font.Bold
            color: Theme.m3_onSurface
        }
    }

    Item { Layout.preferredHeight: 2; Layout.fillWidth: true }

    // ═══════════ مكوّن قائمة الحزم ═══════════
    component PackageList : SegmentedList {
        id: pkgListRoot
        property var pkgModel: []
        property bool showRepo: false

        Layout.fillWidth: true
        implicitHeight: content.fillHeight
            ? pkgModel.length * (itemHeight + spacing)
            : Math.min(pkgModel.length * (itemHeight + spacing), content.maxListHeight)
        Behavior on implicitHeight { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        model: pkgModel
        itemHeight: 54
        outerRadius: 20
        innerRadius: 6
        hoverInner: 14
        itemColor: Theme.m3_surfaceContainerHigh
        itemHoverColor: Theme.m3_surfaceContainerHighest
        itemBorderColor: Qt.alpha(Theme.m3_outlineVariant, 0.22)
        customBorderFn: function(item, idx, hovered) {
            return hovered ? Qt.alpha(Theme.m3_primary, 0.35) : Qt.alpha(Theme.m3_outlineVariant, 0.22)
        }

        itemContent: RowLayout {
            id: rowRoot
            property var itemData: ({})
            property bool isHovered: false
            readonly property var m: content.meta(itemData.repo ?? "pacman")

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            // ── شُوَيصة أيقونة المستودع: يتغير شكلها عند التمرير ──
            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: rowRoot.isHovered ? 11 : 17
                color: rowRoot.m.bg
                Behavior on radius { SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.1 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: rowRoot.m.icon
                    size: 18
                    filled: true
                    color: rowRoot.m.fg
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: rowRoot.itemData.name ?? ""
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.m3_onSurface
                    elide: Text.ElideRight
                }

                RowLayout {
                    spacing: 5

                    Text {
                        visible: text !== ""
                        text: rowRoot.itemData.oldVer ?? ""
                        font.pixelSize: 9
                        font.strikeout: true
                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.6)
                        Layout.maximumWidth: 80
                        elide: Text.ElideRight
                    }

                    MaterialSymbol {
                        visible: (rowRoot.itemData.newVer ?? "") !== ""
                        icon: LayoutMirroring.enabled ? "arrow_back" : "arrow_forward"
                        size: 11
                        iconWeight: 600
                        color: Qt.alpha(Theme.m3_primary, 0.8)
                    }

                    Rectangle {
                        visible: (rowRoot.itemData.newVer ?? "") !== ""
                        implicitWidth: newVerTxt.implicitWidth + 12
                        implicitHeight: 16
                        radius: 8
                        color: Theme.m3_tertiaryContainer

                        Text {
                            id: newVerTxt
                            anchors.centerIn: parent
                            text: rowRoot.itemData.newVer ?? ""
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: Theme.m3_onTertiaryContainer
                            width: Math.min(implicitWidth, 90)
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        visible: (rowRoot.itemData.size ?? 0) > 0
                        text: UpdatesService.formatSize(rowRoot.itemData.size ?? 0)
                        font.pixelSize: 9
                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.7)
                    }
                }
            }

            // ── شارة المستودع: تظهر فقط في تبويب "الكل" ──
            Rectangle {
                visible: pkgListRoot.showRepo
                Layout.preferredHeight: 20
                Layout.preferredWidth: repoTxt.implicitWidth + 16
                radius: 10
                color: rowRoot.m.bg

                Text {
                    id: repoTxt
                    anchors.centerIn: parent
                    text: rowRoot.m.label
                    font.pixelSize: 9
                    font.weight: Font.Black
                    font.capitalization: Font.AllUppercase
                    color: rowRoot.m.fg
                }
            }
        }
    }
}