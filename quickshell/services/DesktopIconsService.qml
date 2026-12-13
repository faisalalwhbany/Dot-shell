// DesktopIconsService.qml
pragma Singleton
import QtQuick

QtObject {
    id: root
    property var layerInstance: null

    // طابور طلبات مؤجلة تُنفَّذ فور اتصال layerInstance (يعالج التحميل الكسول عبر Loader)
    property var _pendingAppIds: []

    onLayerInstanceChanged: {
        if (layerInstance && _pendingAppIds.length > 0) {
            const queue = _pendingAppIds
            _pendingAppIds = []
            for (const id of queue) layerInstance.addAppById(id)
        }
    }

    function isReady() {
        return layerInstance !== null
    }

    function addAppById(id) {
        if (!id) return
        if (layerInstance) {
            layerInstance.addAppById(id)
        } else {
            console.warn("[DesktopIconsService] الطبقة غير محمَّلة بعد، سيُنفَّذ الطلب فور تحميلها:", id)
            _pendingAppIds.push(id)
        }
    }
}