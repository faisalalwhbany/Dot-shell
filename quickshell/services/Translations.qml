pragma Singleton

import QtQuick
import Quickshell
import qs.services
import "i18n" as I18n

Singleton {
    id: root

    readonly property string lang: SettingsManager.language ?? "ar"

    readonly property var fallbackDict: I18n.TranslationsAr.dict

    readonly property var currentDict: {
        switch (lang) {
        case "en":
            return I18n.TranslationsEn.dict
        case "ar":
            return I18n.TranslationsAr.dict
        default:
            return fallbackDict
        }
    }

    function t(key) {
        return currentDict[key] ?? fallbackDict[key] ?? key
    }
}