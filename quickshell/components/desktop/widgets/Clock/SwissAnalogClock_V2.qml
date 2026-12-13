import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.modules.RoundedPolygon
import "../../../../modules/RoundedPolygon/material-shapes.js" as MaterialShapes
import qs.services
import qs.components.desktop.widgets

M3WidgetSurface {
    id: root
    implicitWidth: 340
    implicitHeight: 420

    readonly property color goldBright: "#e2c87a"
    readonly property color goldMid:    "#c9ae78"
    readonly property color goldDim:    "#9c834a"
    readonly property color goldFaint:  Qt.rgba(0.71, 0.59, 0.29, 0.30)
    readonly property color dialDark:   "#141210"
    readonly property color caseGold:   "#8c7a52"

    backgroundGradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary, 0.03 * root.effectiveOpacity) }
        GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.02 * root.effectiveOpacity) }
        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary, 0.03 * root.effectiveOpacity) }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        Item {
            Layout.alignment: Qt.AlignHCenter
            width: 300
            height: 300

            Rectangle {
                anchors.centerIn: parent
                width: 268
                height: 268
                radius: 134
                gradient: Gradient {
                    orientation: Gradient.Conical
                    GradientStop { position: 0.00; color: "#1a1510" }
                    GradientStop { position: 0.15; color: "#6b5830" }
                    GradientStop { position: 0.30; color: "#c4a05e" }
                    GradientStop { position: 0.50; color: "#1a1510" }
                    GradientStop { position: 0.65; color: "#6b5830" }
                    GradientStop { position: 0.80; color: "#c4a05e" }
                    GradientStop { position: 1.00; color: "#1a1510" }
                }
            }

            Rectangle {
                id: dialPlate
                anchors.centerIn: parent
                width: 248
                height: 248
                radius: 124
                gradient: Gradient {
                    orientation: Gradient.Radial
                    GradientStop { position: 0.0; color: "#252018" }
                    GradientStop { position: 0.5; color: "#181610" }
                    GradientStop { position: 1.0; color: "#0e0d09" }
                }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0,0,0,0.60)
                    shadowBlur: 0.9
                    shadowVerticalOffset: 6
                }
            }

            Repeater {
                model: [242, 230, 218]
                delegate: Rectangle {
                    required property int modelData
                    anchors.centerIn: parent
                    width: modelData
                    height: modelData
                    radius: modelData / 2
                    color: "transparent"
                    border.width: 0.5
                    border.color: Qt.rgba(0.72, 0.59, 0.29, modelData === 242 ? 0.25 : 0.07)
                }
            }

            Canvas {
                id: staticCanvas
                anchors.centerIn: parent
                width: 248
                height: 248
                antialiasing: true

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0,0,248,248)
                    var cx=124, cy=124, outerR=114

                    for (var i=0; i<60; i++) {
                        var isQ=(i%15===0), isH=(i%5===0)
                        var ang=(i/60)*Math.PI*2-Math.PI/2
                        var len=isQ?16:isH?11:5
                        var lw=isQ?2.5:isH?1.4:0.7
                        ctx.beginPath()
                        ctx.moveTo(cx+Math.cos(ang)*outerR, cy+Math.sin(ang)*outerR)
                        ctx.lineTo(cx+Math.cos(ang)*(outerR-len), cy+Math.sin(ang)*(outerR-len))
                        ctx.strokeStyle = isQ ? "#c9ae78" : (isH ? "rgba(180,150,70,0.75)" : "rgba(160,130,55,0.25)")
                        ctx.lineWidth=lw
                        ctx.lineCap="round"
                        ctx.stroke()

                        if (isQ) {
                            ctx.beginPath()
                            ctx.arc(cx+Math.cos(ang)*(outerR-len-7), cy+Math.sin(ang)*(outerR-len-7), 2.5, 0, Math.PI*2)
                            ctx.fillStyle="#c9ae78"
                            ctx.fill()
                        }
                    }

                    var rNums=["XII","III","VI","IX"]
                    var rAngs=[-Math.PI/2, 0, Math.PI/2, Math.PI]
                    ctx.font="italic 500 13px 'Georgia', serif"
                    ctx.textAlign="center"
                    ctx.textBaseline="middle"
                    rNums.forEach(function(n,i){
                        ctx.fillStyle="#c9ae78"
                        ctx.fillText(n, cx+Math.cos(rAngs[i])*88, cy+Math.sin(rAngs[i])*88)
                    })

                    var aH=[1,2,4,5,7,8,10,11]
                    ctx.font="400 9px 'Georgia', serif"
                    aH.forEach(function(h){
                        var a=(h/12)*Math.PI*2-Math.PI/2
                        ctx.fillStyle="rgba(180,150,70,0.45)"
                        ctx.fillText(String(h), cx+Math.cos(a)*88, cy+Math.sin(a)*88)
                    })

                    ;[72,80,88].forEach(function(r){
                        ctx.beginPath()
                        ctx.arc(cx,cy,r,0,Math.PI*2)
                        ctx.strokeStyle="rgba(180,150,70,0.06)"
                        ctx.lineWidth=0.5
                        ctx.stroke()
                    })

                    var sdX=cx, sdY=cy+42, sdR=24
                    ctx.beginPath()
                    ctx.arc(sdX,sdY,sdR,0,Math.PI*2)
                    ctx.fillStyle="rgba(14,13,9,0.88)"
                    ctx.fill()
                    ctx.strokeStyle="rgba(180,150,70,0.20)"
                    ctx.lineWidth=0.8
                    ctx.stroke()

                    for (var j=0; j<60; j++) {
                        var a2=(j/60)*Math.PI*2-Math.PI/2
                        var isH2=j%5===0, len2=isH2?5:2.5, lw2=isH2?0.8:0.4
                        ctx.beginPath()
                        ctx.moveTo(sdX+Math.cos(a2)*(sdR-1),sdY+Math.sin(a2)*(sdR-1))
                        ctx.lineTo(sdX+Math.cos(a2)*(sdR-1-len2),sdY+Math.sin(a2)*(sdR-1-len2))
                        ctx.strokeStyle=isH2 ? "rgba(180,150,70,0.50)" : "rgba(160,130,55,0.18)"
                        ctx.lineWidth=lw2
                        ctx.stroke()
                    }

                    ctx.font="italic 400 11px 'Georgia', serif"
                    ctx.textAlign="center"
                    ctx.fillStyle="#c9ae78"
                    ctx.fillText("Horlogerie", cx, cy-20)
                    ctx.font="400 7px 'Georgia', serif"
                    ctx.fillStyle="rgba(180,150,70,0.42)"
                    ctx.fillText("SWISS MADE", cx, cy-9)
                }
            }

            Rectangle {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 38
                anchors.verticalCenterOffset: 0
                width: 22
                height: 18
                radius: 2
                color: "#f0ead6"
                border.width: 0.5
                border.color: Qt.alpha(root.goldMid, 0.35)
                z: 2

                Text {
                    anchors.centerIn: parent
                    text: Qt.formatDate(ClockTimeService.now, "d")
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    font.family: "Georgia"
                    color: "#1a1510"
                }
            }

            Item {
                anchors.centerIn: parent
                width: 248
                height: 248
                z: 3

                Item {
                    width: 1
                    height: 1
                    anchors.centerIn: parent
                    rotation: ClockTimeService.sweepHour * 30

                    Canvas {
                        anchors.centerIn: parent
                        width: 36
                        height: 92
                        antialiasing: true

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.clearRect(0,0,width,height)
                            ctx.translate(width/2, height/2 + 6)
                            ctx.shadowColor = "rgba(0,0,0,0.55)"
                            ctx.shadowBlur = 4
                            ctx.shadowOffsetX = 1
                            ctx.shadowOffsetY = 2
                            ctx.beginPath()
                            ctx.moveTo(-2.5, 13)
                            ctx.lineTo(-4, 0)
                            ctx.lineTo(-4, -19.5)
                            ctx.lineTo(0, -65)
                            ctx.lineTo(4, -19.5)
                            ctx.lineTo(4, 0)
                            ctx.lineTo(2.5, 13)
                            ctx.closePath()
                            ctx.fillStyle = "#d4c28a"
                            ctx.fill()
                            ctx.shadowBlur = 0
                            ctx.beginPath()
                            ctx.moveTo(-3, -19.5)
                            ctx.lineTo(0, -62)
                            ctx.lineTo(3, -19.5)
                            ctx.lineTo(0, -16.5)
                            ctx.closePath()
                            ctx.fillStyle = "rgba(255,255,255,0.14)"
                            ctx.fill()
                        }
                    }
                }

                Item {
                    width: 1
                    height: 1
                    anchors.centerIn: parent
                    rotation: ClockTimeService.sweepMinute * 6

                    Canvas {
                        anchors.centerIn: parent
                        width: 28
                        height: 120
                        antialiasing: true

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.clearRect(0,0,width,height)
                            ctx.translate(width/2, height/2 + 8)
                            ctx.shadowColor = "rgba(0,0,0,0.55)"
                            ctx.shadowBlur = 4
                            ctx.shadowOffsetX = 1
                            ctx.shadowOffsetY = 2
                            ctx.beginPath()
                            ctx.moveTo(-1.75, 17)
                            ctx.lineTo(-2.75, 0)
                            ctx.lineTo(-2.75, -27)
                            ctx.lineTo(0, -90)
                            ctx.lineTo(2.75, -27)
                            ctx.lineTo(2.75, 0)
                            ctx.lineTo(1.75, 17)
                            ctx.closePath()
                            ctx.fillStyle = "#e2d49c"
                            ctx.fill()
                            ctx.shadowBlur = 0
                            ctx.beginPath()
                            ctx.moveTo(-1.75, -27)
                            ctx.lineTo(0, -87)
                            ctx.lineTo(1.75, -27)
                            ctx.lineTo(0, -24)
                            ctx.closePath()
                            ctx.fillStyle = "rgba(255,255,255,0.14)"
                            ctx.fill()
                        }
                    }
                }

                Item {
                    width: 1
                    height: 1
                    anchors.centerIn: parent
                    rotation: ClockTimeService.sweepSecond * 6

                    Rectangle {
                        width: 1.5
                        height: 116
                        radius: 0.75
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -96
                        color: "#c4a05e"
                        antialiasing: true
                    }
                    Rectangle {
                        width: 2
                        height: 20
                        radius: 1
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 20
                        color: "#c4a05e"
                        antialiasing: true
                    }
                    Rectangle {
                        width: 10
                        height: 10
                        radius: 5
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -80
                        color: Qt.rgba(20/255, 16/255, 10/255, 0.92)
                        border.width: 1
                        border.color: "#c4a05e"
                    }
                }

                Item {
                    width: 1
                    height: 1
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 42
                    rotation: ClockTimeService.sweepSecond * 6

                    Rectangle {
                        width: 1.4
                        height: 22
                        radius: 0.7
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -18
                        color: "#e2c87a"
                        antialiasing: true
                    }
                    Rectangle {
                        width: 1.4
                        height: 4
                        radius: 0.7
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 4
                        color: "#e2c87a"
                        antialiasing: true
                    }
                    Rectangle {
                        width: 4
                        height: 4
                        radius: 2
                        anchors.centerIn: parent
                        color: "#1a1510"
                        border.width: 0.7
                        border.color: "#c9ae78"
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    radius: 7
                    color: "#1a1510"
                    border.width: 1.2
                    border.color: "#c9ae78"

                    Rectangle {
                        anchors.centerIn: parent
                        width: 5
                        height: 5
                        radius: 2.5
                        color: "#c9ae78"
                    }
                }
            }
        }
    }
}