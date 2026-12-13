// المعادل الصوتي (EQ) بأسلوب مدمج
            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: 3
                visible: MusicService.isPlaying
                Repeater {
                    model: 3
                    Rectangle {
                        width: 3; radius: 1.5
                        color: Theme.m3_primary
                        height: 6
                        SequentialAnimation on height {
                            loops: Animation.Infinite
                            running: MusicService.isPlaying
                            NumberAnimation { to: 14 + index * 4; duration: 300 + index * 50; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 4;              duration: 300 + index * 50; easing.type: Easing.InOutQuad }
                        }
                    }
                }
            }