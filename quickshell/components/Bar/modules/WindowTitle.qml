// WindowTitle.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Io
import qs.themes 1.0

Rectangle {
    id: windowTitleRoot

    property string activeTitle: "Desktop"
    property string activeClass: ""

    // M3 Expressive: حجم يتمدد بـ spring مع المحتوى
    implicitWidth: Math.max(48, contentLayout.implicitWidth + 36)
    height: 34
    radius: 17

    // M3 Expressive: Surface Container مع حد خفيف
    color: Theme.m3_surfaceContainerLow
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.2)
    border.width: 1

    // Elevation خفيف — المكوّن طافٍ فوق الـ bar
    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Qt.rgba(0, 0, 0, 0.12)
        shadowBlur: 0.6
        shadowVerticalOffset: 2
    }

    // تمدد بـ Spring — خاصية M3 Expressive
    Behavior on implicitWidth {
        NumberAnimation {
            duration: 450
            easing.type: Easing.OutBack
            easing.overshoot: 0.3
        }
    }

    // ===== جلب البيانات =====
    Process {
        id: hyprProc
        command: ["sh", "-c",
            "hyprctl activewindow | awk '/class:/ {c=$2} /title:/ {t=$0; sub(/^[ \\t]*title: /, \"\", t); print c \"|\" t}'"]
        stdout: SplitParser {
            onRead: data => {
                if (data && data.includes("|")) {
                    const parts = data.trim().split("|");
                    windowTitleRoot.activeClass = parts[0] || "";
                    windowTitleRoot.activeTitle = parts[1] || "Desktop";
                } else {
                    windowTitleRoot.activeClass = "";
                    windowTitleRoot.activeTitle = "Desktop";
                }
            }
        }
    }

    Timer {
        interval: 800
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            hyprProc.running = false;
            hyprProc.running = true;
        }
    }

    // ===== المحتوى =====
    RowLayout {
        id: contentLayout
        anchors.centerIn: parent
        spacing: 8

        // ===== الأيقونة =====
        Item {
            id: iconWrapper
            Layout.preferredWidth: activeClass !== "" ? 22 : 0
            Layout.preferredHeight: 22
            visible: activeClass !== ""
            opacity: activeClass !== "" ? 1 : 0

            // M3 Expressive: أيقونة تظهر/تختفي بـ spring scale
            Behavior on Layout.preferredWidth {
                NumberAnimation {
                    duration: 350
                    easing.type: Easing.OutBack
                    easing.overshoot: 0.4
                }
            }
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }

            Image {
                id: appIcon
                anchors.centerIn: parent
                width: 20; height: 20

                property string cleanClass: {
                    let c = activeClass.toLowerCase();
                    if (c.includes(".")) c = c.split(".").pop();
                    return c;
                }

                source: activeClass !== ""
                    ? "image://icon/" + cleanClass
                    : ""
                sourceSize: Qt.size(22, 22)
                fillMode: Image.PreserveAspectFit
                smooth: true

                // Spring scale عند تغيّر الأيقونة
                scale: 1.0
                SequentialAnimation on scale {
                    id: iconSwapAnim
                    running: false
                    NumberAnimation { to: 0.7; duration: 120; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 1.0; duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.6 }
                }

                onSourceChanged: iconSwapAnim.restart()

                onStatusChanged: {
                    if (status === Image.Error) {
                        if (source !== "image://icon/" + activeClass.toLowerCase()) {
                            source = "image://icon/" + activeClass.toLowerCase();
                        } else {
                            source = "image://icon/application-x-executable";
                        }
                    }
                }
            }
        }

        // ===== فاصل خفيف بين الأيقونة والنص =====
        Rectangle {
            width: 1
            height: 14
            radius: 1
            color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
            visible: activeClass !== ""
            opacity: activeClass !== "" ? 0.6 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        // ===== النص =====
        Text {
            id: titleText

            // النص المعروض: اقتطاع عند وجود " — " أو " - " للعناوين الطويلة
            readonly property string displayTitle: {
                const t = windowTitleRoot.activeTitle;
                if (typeof t !== "string" || t === "") return "Desktop";
                // إخفاء اسم التطبيق من العنوان إذا كان مكرراً في النهاية
                const sep = t.includes(" — ") ? " — "
                          : t.includes(" – ") ? " – "
                          : t.includes(" - ")  ? " - "
                          : null;
                if (sep) {
                    const parts = t.split(sep);
                    // إذا كان آخر جزء هو اسم التطبيق، أخفِه
                    const last = parts[parts.length - 1].toLowerCase().trim();
                    if (last === windowTitleRoot.activeClass.toLowerCase()) {
                        return parts.slice(0, -1).join(sep);
                    }
                }
                return t;
            }

            text: displayTitle
            color: Theme.m3_onSurface
            font.pixelSize: 12
            font.weight: Font.Medium
            opacity: 0.9
            Layout.maximumWidth: 200
            elide: Text.ElideRight

            // Crossfade عند تغيّر النص
            Behavior on text {
                SequentialAnimation {
                    NumberAnimation {
                        target: titleText; property: "opacity"
                        to: 0; duration: 100; easing.type: Easing.OutCubic
                    }
                    PropertyAction { }
                    NumberAnimation {
                        target: titleText; property: "opacity"
                        to: 0.9; duration: 180; easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
