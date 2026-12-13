// PrimaryActivityPill.qml
// حبّة أساسية على جانب الجزيرة — تعرض registry.primaryActivities[slot].
// slot 0 = الأساسي الأول، slot 1 = الأساسي الثاني.
// تنكمش لحبّة دائرية صغيرة كلما وُجد نشاط ثانوي في الوسط.
//
// beadFor() يُفوَّض بالكامل إلى renderers.beadFor(kind)، مع الرجوع
// لـ beadFallback العام فقط إن لم يسجّل النوع حبّة خاصة به.

import QtQuick
import qs.themes 1.0

PillBase {
    id: root

    required property var registry     // ActivityRegistry
    required property var renderers    // ActivityRenderers

    // 0 = الأساسي الأول، 1 = الأساسي الثاني
    property int slot: 0

    readonly property var activity: registry.primaryActivities[slot] ?? null
    readonly property bool isBead: registry.secondaryQueue.length > 0 && currentState !== "expanded"

    hasContent: activity !== null
    compactWidthOverride: isBead ? compactHeightOverride : 190
    expandedSize: activity ? renderers.expandedSizeFor(activity.kind) : Qt.size(260, 168)

    compactView: Component {
        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (!root.activity) return null
                if (root.isBead) return root.renderers.beadFor(root.activity.kind) ?? beadFallback
                return root.renderers.compactFor(root.activity.kind)
            }
            onLoaded: if (item) item.activity = Qt.binding(() => root.activity)
        }
    }

    expandedView: Component {
        Loader {
            anchors.fill: parent
            sourceComponent: root.activity ? root.renderers.expandedFor(root.activity.kind) : null
            onLoaded: if (item) item.activity = Qt.binding(() => root.activity)
        }
    }

    // بديل عام للحبّة الدائرية لأي نوع نشاط أساسي لا يملك بديلاً مخصّصاً بعد
    Component {
        id: beadFallback
        Item {
            property var activity: null
            anchors.fill: parent
            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 8; height: width; radius: width / 2
                color: Qt.alpha(Theme.m3_primary, 0.25)
            }
        }
    }
}