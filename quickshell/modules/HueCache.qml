// qs/modules/HueCache.qml
pragma Singleton
import QtQuick

QtObject {
    // خريطة: مفتاح الصورة (source url/path) → القيمة المستخرجة (hue)
    property var _cache: ({})

    function has(key) {
        return key !== undefined && key !== "" && root_cache_has(key)
    }

    function root_cache_has(key) {
        return Object.prototype.hasOwnProperty.call(_cache, key)
    }

    function get(key) {
        return has(key) ? _cache[key] : -1
    }

    function set(key, hue) {
        if (key === undefined || key === "") return
        _cache[key] = hue
    }

    function clear() {
        _cache = ({})
    }
}