// DesktopBackground.qml

import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components.desktop.widgets.Clock
import qs.services
import qs.modules
import qs.themes
import qs.components.desktop
import qs.components.desktop.widgets

Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Background

            // هل هذه الشاشة هي "الأساسية" (المرجع الثابت لحسابات مواضع الأيقونات)؟
            // تبقى نشطة دائماً بصرف النظر عن خيار "إظهار على كل الشاشات".
            readonly property bool isIconsHostScreen: modelData === Quickshell.screens[0]

            // تُنشأ الطبقة على هذه الشاشة إن كانت الأساسية، أو إن كان خيار
            // "إظهار على كل الشاشات" مفعّلاً.
            readonly property bool shouldShowIconsHere: isIconsHostScreen || DesktopIconsLogic.desktopIconsOnAllScreens

            WlrLayershell.keyboardFocus: ((menuLoader.item && menuLoader.item.isAnySubmenuOpen) || (iconsLoader.item && iconsLoader.item.isRenameDialogOpen) || AppFolderFocusState.anyOpen)
                ? WlrKeyboardFocus.OnDemand
                : WlrKeyboardFocus.None

            anchors {
                top: true; left: true; right: true; bottom: true
            }

            margins {
                top: SettingsManager.barHeight
                bottom: _dock.height
            }

            // ── حالة التعديل المشتركة ─────────────────────────────────
            QtObject {
                id: desktopEditState
                property string activeWidgetKey: ""
                property var widgets: []

                function hitAnyWidget(sceneX, sceneY) {
                    const len = desktopEditState.widgets.length;
                    for (let i = 0; i < len; ++i) {
                        const w = desktopEditState.widgets[i];
                        if (!w || !w.visible) continue;
                        if (w.containsScenePoint && w.containsScenePoint(sceneX, sceneY))
                            return true;
                    }
                    return false;
                }

                function exitAllWidgets() {
                    const len = desktopEditState.widgets.length;
                    for (let i = 0; i < len; ++i) {
                        const w = desktopEditState.widgets[i];
                        if (w && w.visible && w.held && w.exitEditMode)
                            w.exitEditMode();
                    }
                    activeWidgetKey = "";
                }

                function clearWidgets() {
                    widgets = [];
                }
            }

            // ── دالة مشتركة لفتح قائمة سياق سطح المكتب (ماوس + لمس) ──
            function openDesktopMenuAt(x, y) {
                if (desktopEditState.hitAnyWidget(x, y)) return;

                // تفعيل الـ Loader إذا لم يكن مفعلاً (أول مرة فقط)
                if (!menuLoader.active)
                    menuLoader.active = true;

                // قائمة الأيقونة إن كانت النقطة فوق أيقونة
                if (iconsLoader.item) {
                    const iconName = iconsLoader.item.iconNameAt(x, y);
                    if (iconName !== "") {
                        iconsLoader.item.openRemoveMenuFor(iconName, x, y);
                        return;
                    }
                }

                // القائمة العامة (بدون خيارات مرتبطة بأيقونة محددة)
                if (menuLoader.item)
                    menuLoader.item.openAt(x, y);
            }

            // ── ماوس / تاتش باد: نقرة للخروج من وضع التعديل ──────────
            TapHandler {
                enabled: desktopEditState.activeWidgetKey !== ""
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: function(eventPoint, button) {
                    const p = eventPoint.position;
                    if (!desktopEditState.hitAnyWidget(p.x, p.y))
                        desktopEditState.exitAllWidgets();
                }
            }

            // ── طبقة الأيقونات: نسخة لكل شاشة عند تفعيل "إظهار على كل الشاشات"،
            //    أو نسخة واحدة فقط على الشاشة الأساسية عند تعطيله ─────
            Loader {
                id: iconsLoader
                anchors.fill: parent
                z: -500
                active: panel.shouldShowIconsHere
                sourceComponent: DesktopIconsLayer {
                    // الشاشة الأساسية فقط تصبح المرجع الثابت لحسابات المواضع،
                    // حتى لو اكتملت نسخة شاشة أخرى قبلها.
                    isPrimaryHost: panel.isIconsHostScreen
                }
            }

            // ── Lazy Loading لقائمة السياق ─────────────────────────
            Loader {
                id: menuLoader
                active: false // لا يتم تحميل القائمة في الذاكرة إلا عند الحاجة

                sourceComponent: DesktopContextMenu {
                    hostPanel: panel
                    editState: desktopEditState
                    iconsLayer: iconsLoader.item
                }
            }

            // ── ماوس / تاتش باد: زر أيمن = قائمة السياق ─────────────
            TapHandler {
                id: rightClickHandler
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                acceptedButtons: Qt.RightButton
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: function(eventPoint, button) {
                    panel.openDesktopMenuAt(eventPoint.position.x, eventPoint.position.y)
                }
            }

            // ── لمس / قلم: نقرة = فتح الأيقونة أو خروج من التعديل،
            //    ضغطة مطوّلة = قائمة السياق ─────────────────────────
            TapHandler {
                id: touchHandler
                acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Stylus
                gesturePolicy: TapHandler.ReleaseWithinBounds
                longPressThreshold: 0.6

                onTapped: function(eventPoint, button) {
                    const p = eventPoint.position

                    // نقرة داخل ويدجت: لا شيء (الويدجت يتولى أمرها)
                    if (desktopEditState.hitAnyWidget(p.x, p.y)) return

                    // وضع التعديل مفعّل: نقرة خارج الويدجت = خروج فقط
                    if (desktopEditState.activeWidgetKey !== "") {
                        desktopEditState.exitAllWidgets()
                        return
                    }

                    // الوضع العادي: فتح الأيقونة
                    if (iconsLoader.item)
                        iconsLoader.item.activateIconAt(p.x, p.y)
                }

                onLongPressed: {
                    // أثناء التعديل: لا تفتح قائمة السياق
                    if (desktopEditState.activeWidgetKey !== "") return
                    panel.openDesktopMenuAt(point.position.x, point.position.y)
                }
            }

            // ── كل الودجات مفصولة الآن في ملف مستقل ─────────────────
            DesktopWidgetsLayer {
                id: desktopWidgetsLayer
                hostPanel: panel
                editState: desktopEditState
                isPrimaryHost: panel.isIconsHostScreen
            }
        }
    }
}