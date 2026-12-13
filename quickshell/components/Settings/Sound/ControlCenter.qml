import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.components.Settings

ContentCard {
    id: cardRoot
    Layout.fillWidth: true
    cardTitle: "مؤثرات الصوت — EasyEffects"
    Rectangle {
        id: root
        Layout.fillWidth: true
        height: 600
        color: "#1e1e2e" // لون خلفية داكن احترافي
        radius: 12

        // افترض أن الخدمة مسجلة باسم EasyEffectsService في المشروع
        // يمكنك استيرادها إذا لزم الأمر: import Your.Module.Path

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20

            // ══════════════════════════════════════════════════
            // ── الشريط العلوي (Header & Global Bypass)
            // ══════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true
                
                ColumnLayout {
                    spacing: 5
                    Label {
                        text: "EasyEffects Control Center"
                        font.pixelSize: 24
                        font.bold: true
                        color: "#cdd6f4"
                    }
                    Label {
                        text: EasyEffectsService.available ? "Service is Running" : "EasyEffects not found"
                        color: EasyEffectsService.available ? "#a6e3a1" : "#f38ba8"
                        font.pixelSize: 12
                    }
                }

                Item { Layout.fillWidth: true }

                Button {
                    text: "Open App"
                    onClicked: EasyEffectsService.openApp()
                }

                Switch {
                    text: EasyEffectsService.bypassed ? "Bypassed" : "Active"
                    checked: !EasyEffectsService.bypassed
                    onClicked: EasyEffectsService.toggleBypass()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#45475a"
            }

            // ══════════════════════════════════════════════════
            // ── قسم اختيار القوالب (Presets)
            // ══════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true
                spacing: 20

                // قوالب المخرجات (Output Presets)
                GroupBox {
                    title: "Output Presets"
                    Layout.fillWidth: true
                    
                    RowLayout {
                        anchors.fill: parent
                        ComboBox {
                            id: outputCombo
                            Layout.fillWidth: true
                            model: EasyEffectsService.outputPresets
                            currentIndex: EasyEffectsService.outputPresets.indexOf(EasyEffectsService.activeOutputPreset)
                            onActivated: EasyEffectsService.loadOutputPreset(currentText)
                        }
                        Button {
                            text: "Edit EQ"
                            enabled: outputCombo.currentText !== ""
                            onClicked: EasyEffectsService.openPresetForEdit(outputCombo.currentText, "output")
                        }
                    }
                }

                // قوالب المدخلات (Input Presets)
                GroupBox {
                    title: "Input Presets"
                    Layout.fillWidth: true
                    
                    RowLayout {
                        anchors.fill: parent
                        ComboBox {
                            id: inputCombo
                            Layout.fillWidth: true
                            model: EasyEffectsService.inputPresets
                            currentIndex: EasyEffectsService.inputPresets.indexOf(EasyEffectsService.activeInputPreset)
                            onActivated: EasyEffectsService.loadInputPreset(currentText)
                        }
                        Button {
                            text: "Edit EQ"
                            enabled: inputCombo.currentText !== ""
                            onClicked: EasyEffectsService.openPresetForEdit(inputCombo.currentText, "input")
                        }
                    }
                }
            }

            // ══════════════════════════════════════════════════
            // ── محرر المعادل الصوتي (Equalizer Editor)
            // ══════════════════════════════════════════════════
            GroupBox {
                title: EasyEffectsService.editingPresetName !== "" ? 
                    ("Equalizer: " + EasyEffectsService.editingPresetName + " (" + EasyEffectsService.editingPresetType + ")") : 
                    "Equalizer (No Preset Selected for Editing)"
                Layout.fillWidth: true
                Layout.fillHeight: true
                enabled: EasyEffectsService.editingPresetData !== null

                ColumnLayout {
                    anchors.fill: parent

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        // إنشاء 10 مزلقات (Sliders) للترددات العشرة
                        // إنشاء 10 مزلقات (Sliders) للترددات العشرة
                        Repeater {
                            model: 10 // 10 bands as defined in _emptyPresetTemplate
                            
                            ColumnLayout {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                
                                Label {
                                    // ربطنا النص بقيمة المزلق مباشرة ليكون سريع الاستجابة (Real-time)
                                    text: eqSlider.value.toFixed(1) + " dB"
                                    color: "#89b4fa"
                                    font.pixelSize: 11
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                Slider {
                                    id: eqSlider
                                    Layout.fillHeight: true
                                    Layout.alignment: Qt.AlignHCenter
                                    orientation: Qt.Vertical
                                    from: -20.0
                                    to: 20.0
                                    stepSize: 0.1

                                    // وظيفة داخلية لتحديث قيمة السلايدر من الـ JSON
                                    function syncValue() {
                                        if (!EasyEffectsService.editingPresetData) return;
                                        
                                        try {
                                            let type = EasyEffectsService.editingPresetType;
                                            let data = EasyEffectsService.editingPresetData;
                                            
                                            // الوصول الآمن للبيانات (نستخدم [type] لأنها قد تكون input أو output)
                                            if (data && data[type] && data[type].equalizer) {
                                                let gain = data[type].equalizer.left["band" + index].gain;
                                                eqSlider.value = gain;
                                                console.log("Synced band " + index + " to: " + gain);
                                            }
                                        } catch(e) {
                                            console.log("Error syncing slider " + index + ": " + e);
                                        }
                                    }

                                    // استمع للإشارات القادمة من الخدمة
                                    Connections {
                                        target: EasyEffectsService
                                        
                                        // 1. عند اختيار بريست جديد واكتمال تحميل بياناته
                                        function onPresetDataLoaded() {
                                            syncValue();
                                        }

                                        // 2. عند حدوث أي تحديث عام للبيانات (اختياري)
                                        function on_DataVersionChanged() {
                                            if (!eqSlider.pressed) {
                                                syncValue();
                                            }
                                        }
                                    }

                                    // إرسال التعديل للخدمة أثناء التحريك
                                    onMoved: {
                                        EasyEffectsService.setEqBandGain(index, value);
                                    }

                                    // عند ظهور الواجهة لأول مرة
                                    Component.onCompleted: syncValue()
                                }

                                Label {
                                    // عرض الترددات التقريبية أسفل كل مزلق
                                    text: ["32", "64", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"][index]
                                    color: "#bac2de"
                                    font.pixelSize: 12
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true } // spacer

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        
                        Button {
                            text: "Discard Changes"
                            onClicked: {
                                // إعادة تحميل القالب الأصلي لرمي التعديلات
                                EasyEffectsService.openPresetForEdit(EasyEffectsService.editingPresetName, EasyEffectsService.editingPresetType)
                            }
                        }
                        
                        Button {
                            text: "Save Preset"
                            highlighted: true
                            onClicked: EasyEffectsService.saveEditingPreset()
                        }
                    }
                }
            }
        }
    }
}