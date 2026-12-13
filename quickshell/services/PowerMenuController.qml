// PowerMenuController.qml
// متحكّم بسيط (Singleton) لحالة ظهور نافذة البور.
// ضعه في مجلد الخدمات لديك (نفس مكان MusicService.qml مثلاً) مع
// تعديل مسار الاستيراد qs.services في الملفات الأخرى إن اختلف.

pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: controller

    property bool visible: false

    function open() { visible = true }
    function close() { visible = false }
    function toggle() { visible = !visible }
}