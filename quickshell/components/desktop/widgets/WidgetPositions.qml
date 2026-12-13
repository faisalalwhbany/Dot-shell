pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // ── القيم الافتراضية (موضع + حجم) ──
    property var defaults: ({
        battery:          { x: 50,   y: 100,  w: 500, h: 350 },
        clock:            { x: 50,   y: 470,  w: 500, h: 350 },
        weather:          { x: 50,   y: 860,  w: 500, h: 350 },
        calendar:         { x: 650,  y: 100,  w: 450, h: 380 },
        hijriCalendar:    { x: 1060, y: 100,  w: 480, h: 380 },
        music:            { x: 650,  y: 560,  w: 520, h: 265 },
        prayerTimes:      { x: 1220, y: 560,  w: 500, h: 300 },
        systemMonitor:    { x: 650,  y: 920,  w: 450, h: 170 },
        digitalClock_V2:  { x: 700,  y: 300,  w: 0,   h: 0   },
        swissAnalogClock: { x: 800,  y: 900,  w: 0,   h: 0   },
        swissAnalogClock_V2:  { x: 800, y: 600, w: 0,  h: 0  },
        weatherWidget_V2: { x: 570,  y: 350,  w: 0,   h: 0   },
        weatherWidget_V3: { x: 570,  y: 70,   w: 0,   h: 0   },
        weatherWidget_V4: { x: 570,  y: 350,  w: 0,   h: 0   },
        musicWidgetCircular: { x: 650,  y: 500,  w: 300,   h: 300   },
        vinylMusicWidget: { x: 650,  y: 500,  w: 300,   h: 300   },
        weatherWidgetCompact: { x: 650,  y: 500,  w: 300,   h: 300   },
        appFolderWidget: { x: 650,  y: 550,  w: 300,   h: 300   }
        
    })

    // ── مساعدات ──
    function clone(obj) {
        return JSON.parse(JSON.stringify(obj))
    }

    function validPos(obj) {
        return obj && typeof obj.x === "number" && typeof obj.y === "number"
    }

    function validSize(obj) {
        return obj && typeof obj.w === "number" && typeof obj.h === "number"
    }

    // ── ملف JSON ──
    FileView {
        id: fileView
        path: Quickshell.shellDir + "/widget-positions.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter

            property var battery:          root.clone(root.defaults.battery)
            property var clock:            root.clone(root.defaults.clock)
            property var weather:          root.clone(root.defaults.weather)
            property var calendar:         root.clone(root.defaults.calendar)
            property var hijriCalendar:    root.clone(root.defaults.hijriCalendar)
            property var music:            root.clone(root.defaults.music)
            property var prayerTimes:      root.clone(root.defaults.prayerTimes)
            property var systemMonitor:    root.clone(root.defaults.systemMonitor)
            property var digitalClock_V2:  root.clone(root.defaults.digitalClock_V2)
            property var swissAnalogClock: root.clone(root.defaults.swissAnalogClock)
            property var swissAnalogClock_V2: root.clone(root.defaults.swissAnalogClock_V2)
            property var weatherWidget_V2: root.clone(root.defaults.weatherWidget_V2)
            property var weatherWidget_V3: root.clone(root.defaults.weatherWidget_V3)
            property var weatherWidget_V4: root.clone(root.defaults.weatherWidget_V4)
            property var musicWidgetCircular: root.clone(root.defaults.musicWidgetCircular)
            property var vinylMusicWidget: root.clone(root.defaults.vinylMusicWidget)
            property var weatherWidgetCompact: root.clone(root.defaults.weatherWidgetCompact)
            property var appFolderWidget: root.clone(root.defaults.appFolderWidget)
        }
    }

    // ── API: الموضع ──
    function getPos(key) {
        const fallback = defaults[key] || { x: 0, y: 0 }
        const value = adapter[key]
        return validPos(value) ? { x: value.x, y: value.y } : { x: fallback.x, y: fallback.y }
    }

    function setPos(key, x, y) {
        if (!(key in defaults)) return
        const current = adapter[key] || {}
        adapter[key] = {
            x: Math.round(x),
            y: Math.round(y),
            w: current.w !== undefined ? current.w : 0,
            h: current.h !== undefined ? current.h : 0
        }
    }

    // ── API: الحجم ──
    function getSize(key) {
        const fallback = defaults[key] || { w: 0, h: 0 }
        const value = adapter[key]
        if (validSize(value) && (value.w > 0 || value.h > 0))
            return { w: value.w, h: value.h }
        return { w: fallback.w || 0, h: fallback.h || 0 }
    }

    function setSize(key, w, h) {
        if (!(key in defaults)) return
        const current = adapter[key] || {}
        adapter[key] = {
            x: current.x !== undefined ? current.x : (defaults[key].x || 0),
            y: current.y !== undefined ? current.y : (defaults[key].y || 0),
            w: Math.round(w),
            h: Math.round(h)
        }
    }

    // ── إعادة تعيين الكل ──
    function resetAll() {
        for (const key in defaults)
            adapter[key] = clone(defaults[key])
    }
}