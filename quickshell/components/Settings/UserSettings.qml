// components/Settings/UserSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property bool isAr: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isAr ? arText : enText }

    property string userSearchFilter: ""
    readonly property var filteredUsers: {
        const q = userSearchFilter.trim().toLowerCase()
        if (q === "") return UserService.userList
        return UserService.userList.filter(u =>
            u.name.toLowerCase().indexOf(q) >= 0 ||
            (u.gecos && u.gecos.toLowerCase().indexOf(q) >= 0)
        )
    }

    // =========================================================================
    // 1. نافذة تغيير كلمة المرور (مع مؤشر القوة ومولّد كلمات المرور)
    // =========================================================================
    Item {
        id: passwordDialog
        property bool isOpen: false
        property string username: ""
        property bool showPassword: false
        readonly property var strength: UserService.evaluatePasswordStrength(newPassInput.text)

        anchors.fill: parent
        z: 100
        visible: opacity > 0
        opacity: isOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.InOutQuad } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    passwordDialog.isOpen = false
                    newPassInput.text = ""
                    confirmPassInput.text = ""
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 380
            height: passCol.implicitHeight + 48
            radius: 28
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_primary, 0.3)
            border.width: 1
            scale: passwordDialog.isOpen ? 1.0 : 0.88
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1.0; shadowVerticalOffset: 8; shadowColor: Qt.rgba(0,0,0,0.35) }

            ColumnLayout {
                id: passCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 24
                spacing: 14

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 52; height: 52; radius: 18
                    color: Qt.alpha(Theme.m3_primary, 0.15)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "password"
                        size: 26
                        filled: true
                        color: Theme.m3_primary
                    }
                }

                Text {
                    text: Translations.t("user_change_password")
                    font.pixelSize: 18; font.weight: Font.Black
                    color: Theme.m3_onSurface; Layout.alignment: Qt.AlignHCenter
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    height: 26
                    implicitWidth: targetUserRow.implicitWidth + 18
                    radius: 13
                    color: Theme.m3_primaryContainer
                    RowLayout {
                        id: targetUserRow
                        anchors.centerIn: parent
                        spacing: 6
                        MaterialSymbol { icon: "person"; size: 14; filled: true; color: Theme.m3_onPrimaryContainer }
                        Text {
                            text: passwordDialog.username
                            font.pixelSize: 12; font.weight: Font.Black
                            color: Theme.m3_onPrimaryContainer
                        }
                    }
                }

                // حقل كلمة المرور الجديدة + زر إظهار + زر توليد
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 16
                    color: Theme.m3_surfaceContainerHighest
                    border.color: newPassInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.5)
                    border.width: newPassInput.activeFocus ? 1.5 : 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 8
                        spacing: 6

                        TextInput {
                            id: newPassInput
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: passwordDialog.showPassword ? TextInput.Normal : TextInput.Password
                            font.pixelSize: 14
                            color: Theme.m3_onSurface
                            selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                            Text {
                                visible: !newPassInput.text && !newPassInput.activeFocus
                                text: Translations.t("user_new_password")
                                font: newPassInput.font; color: Qt.alpha(Theme.m3_onSurface, 0.45)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        // زر توليد كلمة مرور قوية
                        Rectangle {
                            width: 32; height: 32; radius: 11
                            color: genPassMouse.containsMouse ? Qt.alpha(Theme.m3_tertiary, 0.18) : "transparent"
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "auto_fix_high"
                                size: 17
                                color: Theme.m3_tertiary
                            }
                            MouseArea {
                                id: genPassMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const generated = UserService.generateSecurePassword(14)
                                    newPassInput.text = generated
                                    confirmPassInput.text = generated
                                    passwordDialog.showPassword = true
                                }
                            }
                        }

                        // زر إظهار/إخفاء
                        Rectangle {
                            width: 32; height: 32; radius: 11
                            color: eyePassMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: passwordDialog.showPassword ? "visibility_off" : "visibility"
                                size: 17
                                color: Theme.m3_onSurfaceVariant
                            }
                            MouseArea {
                                id: eyePassMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: passwordDialog.showPassword = !passwordDialog.showPassword
                            }
                        }
                    }
                }

                // شريط مؤشر قوة كلمة المرور
                ColumnLayout {
                    visible: newPassInput.text.length > 0
                    Layout.fillWidth: true
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: 4
                            delegate: Rectangle {
                                required property int index
                                Layout.fillWidth: true
                                height: 5; radius: 2.5
                                readonly property color barColor: {
                                    if (passwordDialog.strength.score === 1) return Theme.m3_error
                                    if (passwordDialog.strength.score === 2) return Theme.m3_tertiary
                                    if (passwordDialog.strength.score === 3) return Theme.m3_secondary
                                    return Theme.m3_primary
                                }
                                color: index < passwordDialog.strength.score
                                       ? barColor
                                       : Qt.alpha(Theme.m3_onSurface, 0.12)
                                Behavior on color { ColorAnimation { duration: 180 } }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: root.tr("قوة كلمة المرور:", "Password strength:")
                            font.pixelSize: 11
                            color: Theme.m3_onSurfaceVariant
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: passwordDialog.strength.label
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: passwordDialog.strength.score <= 1 ? Theme.m3_error : Theme.m3_primary
                        }
                    }
                }

                // حقل تأكيد كلمة المرور
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 16
                    color: Theme.m3_surfaceContainerHighest
                    border.color: confirmPassInput.text !== newPassInput.text && confirmPassInput.text
                        ? Theme.m3_error : (confirmPassInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.5))
                    border.width: 1
                    TextInput {
                        id: confirmPassInput
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: passwordDialog.showPassword ? TextInput.Normal : TextInput.Password
                        font.pixelSize: 14
                        color: Theme.m3_onSurface; selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                        Text {
                            visible: !confirmPassInput.text && !confirmPassInput.activeFocus
                            text: Translations.t("user_confirm_password")
                            font: confirmPassInput.font; color: Qt.alpha(Theme.m3_onSurface, 0.45)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Text {
                    visible: confirmPassInput.text && confirmPassInput.text !== newPassInput.text
                    text: Translations.t("user_passwords_mismatch")
                    font.pixelSize: 11; font.weight: Font.Bold
                    color: Theme.m3_error; Layout.alignment: Qt.AlignHCenter
                }

                RowLayout {
                    Layout.fillWidth: true; Layout.topMargin: 4; spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; height: 44; radius: 22
                        color: cancelPassMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: cancelPassMouse.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Text { anchors.centerIn: parent; text: Translations.t("cancel"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                        MouseArea {
                            id: cancelPassMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                passwordDialog.isOpen = false
                                passwordDialog.showPassword = false
                                newPassInput.text = ""
                                confirmPassInput.text = ""
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 44; radius: 22
                        enabled: newPassInput.text.length >= 6 && newPassInput.text === confirmPassInput.text
                        opacity: enabled ? 1.0 : 0.4
                        color: confirmPassMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: confirmPassMouse.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Text {
                            anchors.centerIn: parent
                            text: Translations.t("user_confirm_change")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: confirmPassMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        }
                        MouseArea {
                            id: confirmPassMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                UserService.changePassword(passwordDialog.username, newPassInput.text)
                                passwordDialog.isOpen = false
                                passwordDialog.showPassword = false
                                newPassInput.text = ""
                                confirmPassInput.text = ""
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2. نافذة إضافة مستخدم جديد (مع التحقق الفوري من اسم المستخدم)
    // =========================================================================
    Item {
        id: addUserDialog
        property bool isOpen: false
        readonly property bool validName: UserService.isValidUsername(newUsernameInput.text)

        anchors.fill: parent; z: 100
        visible: opacity > 0; opacity: isOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.InOutQuad } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea { anchors.fill: parent; onClicked: addUserDialog.isOpen = false }
        }

        Rectangle {
            anchors.centerIn: parent; width: 380
            height: addUserCol.implicitHeight + 48; radius: 28
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_primary, 0.3); border.width: 1
            scale: addUserDialog.isOpen ? 1.0 : 0.88
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1.0; shadowVerticalOffset: 8; shadowColor: Qt.rgba(0,0,0,0.35) }

            ColumnLayout {
                id: addUserCol
                anchors.top: parent.top; anchors.left: parent.left
                anchors.right: parent.right; anchors.margins: 24
                spacing: 14

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 52; height: 52; radius: 18
                    color: Qt.alpha(Theme.m3_primary, 0.15)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "person_add"
                        size: 26
                        filled: true
                        color: Theme.m3_primary
                    }
                }

                Text {
                    text: Translations.t("user_add_new")
                    font.pixelSize: 18; font.weight: Font.Black
                    color: Theme.m3_onSurface; Layout.alignment: Qt.AlignHCenter
                }

                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 16
                    color: Theme.m3_surfaceContainerHighest
                    border.color: (newUsernameInput.text.length > 0 && !addUserDialog.validName)
                        ? Theme.m3_error
                        : (newUsernameInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.5))
                    border.width: 1
                    TextInput {
                        id: newUsernameInput
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter; font.pixelSize: 14
                        color: Theme.m3_onSurface; selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                        Text {
                            visible: !newUsernameInput.text && !newUsernameInput.activeFocus
                            text: Translations.t("user_username_placeholder")
                            font: newUsernameInput.font; color: Qt.alpha(Theme.m3_onSurface, 0.45)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Text {
                    visible: newUsernameInput.text.length > 0 && !addUserDialog.validName
                    text: root.tr("يجب أن يبدأ بحرف إنجليزي صغير ويحتوي على أحرف أو أرقام فقط", "Must start with lowercase letter (a-z, 0-9, _, -)")
                    font.pixelSize: 10
                    color: Theme.m3_error
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 16
                    color: Theme.m3_surfaceContainerHighest
                    border.color: newFullnameInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.5)
                    border.width: 1
                    TextInput {
                        id: newFullnameInput
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter; font.pixelSize: 14
                        color: Theme.m3_onSurface; selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                        Text {
                            visible: !newFullnameInput.text && !newFullnameInput.activeFocus
                            text: Translations.t("user_fullname_placeholder")
                            font: newFullnameInput.font; color: Qt.alpha(Theme.m3_onSurface, 0.45)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 56; radius: 18
                    color: newUserSudoToggle.on ? Qt.alpha(Theme.m3_tertiaryContainer, 0.55) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                    border.color: newUserSudoToggle.on ? Qt.alpha(Theme.m3_tertiary, 0.45) : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                    border.width: 1
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 14; spacing: 12
                        MaterialSymbol { icon: "admin_panel_settings"; size: 20; filled: true; color: Theme.m3_tertiary }
                        Text { text: Translations.t("user_grant_sudo"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        Rectangle {
                            id: newUserSudoToggle; property bool on: false
                            width: 48; height: 26; radius: 13
                            color: on ? Theme.m3_tertiary : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                            border.color: on ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outline, 0.5)
                            border.width: 1.5
                            Behavior on color { ColorAnimation { duration: 200 } }
                            Rectangle {
                                width: newUserSudoToggle.on ? 20 : 14; height: width; radius: width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                x: newUserSudoToggle.on ? parent.width - width - 3 : 5
                                color: newUserSudoToggle.on ? Theme.m3_onTertiary : Theme.m3_outline
                                Behavior on x { SpringAnimation { spring: 5.5; damping: 0.7 } }
                                Behavior on width { NumberAnimation { duration: 180 } }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: newUserSudoToggle.on = !newUserSudoToggle.on }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true; Layout.topMargin: 4; spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; height: 44; radius: 22
                        color: cancelAddMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: cancelAddMouse.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        Text { anchors.centerIn: parent; text: Translations.t("cancel"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                        MouseArea {
                            id: cancelAddMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                addUserDialog.isOpen = false
                                newUsernameInput.text = ""
                                newFullnameInput.text = ""
                                newUserSudoToggle.on = false
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 44; radius: 22
                        enabled: addUserDialog.validName; opacity: enabled ? 1.0 : 0.4
                        color: confirmAddMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: confirmAddMouse.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        Text {
                            anchors.centerIn: parent
                            text: Translations.t("user_create")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: confirmAddMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        }
                        MouseArea {
                            id: confirmAddMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                UserService.createUser(newUsernameInput.text, newFullnameInput.text, newUserSudoToggle.on)
                                addUserDialog.isOpen = false
                                newUsernameInput.text = ""
                                newFullnameInput.text = ""
                                newUserSudoToggle.on = false
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 3. نافذة تأكيد حذف المستخدم
    // =========================================================================
    Item {
        id: deleteConfirmDialog
        property bool isOpen: false
        property string username: ""
        anchors.fill: parent; z: 100
        visible: opacity > 0; opacity: isOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.InOutQuad } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea { anchors.fill: parent; onClicked: deleteConfirmDialog.isOpen = false }
        }

        Rectangle {
            anchors.centerIn: parent; width: 350; height: 228; radius: 28
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1
            scale: deleteConfirmDialog.isOpen ? 1.0 : 0.88
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1.0; shadowVerticalOffset: 8; shadowColor: Qt.rgba(0,0,0,0.35) }

            ColumnLayout {
                anchors.fill: parent; anchors.margins: 24; spacing: 12

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 52; height: 52; radius: 18
                    color: Qt.alpha(Theme.m3_error, 0.15)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "person_remove"
                        size: 26
                        filled: true
                        color: Theme.m3_error
                    }
                }

                Text {
                    text: Translations.t("user_delete_confirm_title")
                    font.pixelSize: 18; font.weight: Font.Black
                    color: Theme.m3_onSurface; Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: Translations.t("user_delete_confirm_body_1") + " " + deleteConfirmDialog.username + " " + Translations.t("user_delete_confirm_body_2")
                    font.pixelSize: 12; font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true; spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; height: 44; radius: 22
                        color: cancelDelMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: cancelDelMouse.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        Text { anchors.centerIn: parent; text: Translations.t("cancel"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                        MouseArea {
                            id: cancelDelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: deleteConfirmDialog.isOpen = false
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 44; radius: 22
                        color: confirmDelMouse.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.85)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: confirmDelMouse.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        Text { anchors.centerIn: parent; text: Translations.t("user_confirm_delete"); font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onError }
                        MouseArea {
                            id: confirmDelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                UserService.deleteUser(deleteConfirmDialog.username)
                                deleteConfirmDialog.isOpen = false
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 4. المحتوى الرئيسي (Material 3 Expressive Layout)
    // =========================================================================
    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar; policy: ScrollBar.AsNeeded; width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: mainCol
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // ═════════════════════════════════════════════════════════════════
            // أ) بطاقة الملف الشخصي البارزة (Hero Profile Card)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("user_profile_title")
                cardSubtitle: UserService.currentHome
                cardIcon: "account_circle"
                cardBadge: UserService.currentUid !== "" ? ("UID " + UserService.currentUid) : ""
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // بانر الهوية الشخصية والصورة الرمزية
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 112
                    radius: 22
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.65) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35) }
                    }
                    border.color: Qt.alpha(Theme.m3_primary, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 16

                        // حاوية الصورة الرمزية
                        Item {
                            width: 76; height: 76

                            Rectangle {
                                id: avatarContainer
                                anchors.fill: parent
                                radius: 26
                                color: Theme.m3_primary
                                clip: true
                                border.color: Qt.alpha(Theme.m3_primary, 0.45)
                                border.width: 2

                                Image {
                                    id: avatarImg
                                    anchors.fill: parent
                                    source: UserService.avatarPath !== ""
                                            ? ("file://" + UserService.avatarPath + "?rev=" + UserService.avatarRevision)
                                            : ""
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                    cache: false
                                    visible: status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: avatarImg.status !== Image.Ready
                                    text: UserService.currentUser.charAt(0).toUpperCase()
                                    font.pixelSize: 30
                                    font.weight: Font.Black
                                    color: Theme.m3_onPrimary
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: Qt.rgba(0, 0, 0, avatarHoverMouse.containsMouse ? 0.52 : 0)
                                    Behavior on color { ColorAnimation { duration: 180 } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "photo_camera"
                                        size: 24
                                        filled: true
                                        color: "white"
                                        opacity: avatarHoverMouse.containsMouse ? 1.0 : 0.0
                                        Behavior on opacity { NumberAnimation { duration: 180 } }
                                    }

                                    MouseArea {
                                        id: avatarHoverMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: UserService.pickAvatar()
                                    }
                                }
                            }

                            // زر إزالة الصورة الشخصية عند وجودها
                            Rectangle {
                                visible: UserService.avatarPath !== ""
                                width: 24; height: 24; radius: 12
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: -3
                                color: Theme.m3_error
                                border.color: Theme.m3_surfaceContainer
                                border.width: 2

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "close"
                                    size: 13
                                    iconWeight: 700
                                    color: Theme.m3_onError
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: UserService.removeAvatar()
                                }
                            }
                        }

                        // بيانات المستخدم والشارات
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            RowLayout {
                                spacing: 8
                                Text {
                                    text: UserService.userList.find(u => u.name === UserService.currentUser)?.gecos || UserService.currentUser
                                    font.pixelSize: 18
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: UserService.isAdmin
                                    height: 22
                                    implicitWidth: adminBadgeRow.implicitWidth + 14
                                    radius: 11
                                    color: Theme.m3_tertiaryContainer
                                    border.color: Qt.alpha(Theme.m3_tertiary, 0.35)
                                    border.width: 1

                                    RowLayout {
                                        id: adminBadgeRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        MaterialSymbol { icon: "verified_user"; size: 13; filled: true; color: Theme.m3_onTertiaryContainer }
                                        Text {
                                            text: Translations.t("user_admin_badge")
                                            font.pixelSize: 10
                                            font.weight: Font.Black
                                            color: Theme.m3_onTertiaryContainer
                                        }
                                    }
                                }
                            }

                            Text {
                                text: "@" + UserService.currentUser + "  •  " + UserService.currentGroup + "  •  " + UserService.currentShell.split("/").pop()
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                            }

                            // شرائح المجموعات النشطة (Top 4 Groups)
                            RowLayout {
                                spacing: 5
                                visible: UserService.currentGroups.length > 0

                                Repeater {
                                    model: UserService.currentGroups.slice(0, 4)
                                    delegate: Rectangle {
                                        required property string modelData
                                        height: 20
                                        implicitWidth: grpTxt.implicitWidth + 12
                                        radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.14)
                                        Text {
                                            id: grpTxt
                                            anchors.centerIn: parent
                                            text: modelData
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: Theme.m3_primary
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // تعديل الاسم المعروض بنمط (تحرير -> حفظ / إلغاء)
                Rectangle {
                    id: displayNameBox
                    property bool editingName: false
                    readonly property string resolvedDisplayName:
                        UserService.userList.find(u => u.name === UserService.currentUser)?.gecos ?? UserService.currentUser

                    function startEditing() {
                        displayNameInput.text = resolvedDisplayName
                        editingName = true
                        displayNameInput.forceActiveFocus()
                        displayNameInput.selectAll()
                    }

                    function cancelEditing() {
                        displayNameInput.text = resolvedDisplayName
                        editingName = false
                        displayNameInput.focus = false
                    }

                    function commitEditing() {
                        const trimmed = displayNameInput.text.trim()
                        if (trimmed !== "" && trimmed !== resolvedDisplayName) {
                            UserService.changeDisplayName(UserService.currentUser, trimmed)
                        }
                        editingName = false
                        displayNameInput.focus = false
                    }

                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: nameCol.implicitHeight + 22
                    radius: 20
                    color: editingName
                           ? Qt.alpha(Theme.m3_primaryContainer, 0.22)
                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: editingName
                                  ? Qt.alpha(Theme.m3_primary, 0.45)
                                  : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: editingName ? 1.5 : 1

                    Behavior on color        { ColorAnimation { duration: 180 } }
                    Behavior on border.color { ColorAnimation { duration: 180 } }

                    ColumnLayout {
                        id: nameCol
                        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            MaterialSymbol { icon: "badge"; size: 17; filled: true; color: Theme.m3_primary }
                            Text {
                                Layout.fillWidth: true
                                text: Translations.t("user_display_name")
                                font.pixelSize: 13; font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }
                            Text {
                                visible: displayNameBox.editingName
                                text: root.tr("وضع التحرير", "Editing")
                                font.pixelSize: 10; font.weight: Font.Black
                                color: Theme.m3_primary
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            // حقل الاسم المعروض (مقفل افتراضياً)
                            Rectangle {
                                Layout.fillWidth: true
                                height: 46; radius: 15
                                color: displayNameBox.editingName
                                       ? Theme.m3_surfaceContainerHigh
                                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.45)
                                border.color: displayNameBox.editingName
                                              ? Theme.m3_primary
                                              : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                                border.width: displayNameBox.editingName ? 1.5 : 1

                                Behavior on color        { ColorAnimation { duration: 160 } }
                                Behavior on border.color { ColorAnimation { duration: 160 } }

                                TextInput {
                                    id: displayNameInput
                                    anchors.fill: parent
                                    anchors.leftMargin: 14; anchors.rightMargin: 14
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.pixelSize: 14
                                    font.weight: displayNameBox.editingName ? Font.Bold : Font.DemiBold
                                    color: displayNameBox.editingName
                                           ? Theme.m3_onSurface
                                           : Qt.alpha(Theme.m3_onSurface, 0.78)
                                    selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                                    enabled: displayNameBox.editingName
                                    readOnly: !displayNameBox.editingName
                                    text: displayNameBox.resolvedDisplayName

                                    Keys.onReturnPressed: displayNameBox.commitEditing()
                                    Keys.onEnterPressed:  displayNameBox.commitEditing()
                                    Keys.onEscapePressed: displayNameBox.cancelEditing()
                                }
                            }

                            // 1) زر "تحرير" (يظهر في وضع القراءة فقط)
                            Rectangle {
                                visible: !displayNameBox.editingName
                                height: 46
                                implicitWidth: editNameRow.implicitWidth + 24
                                radius: editNameMouse.containsPress ? 12 : 23
                                scale: editNameMouse.containsPress ? 0.95 : 1.0
                                color: editNameMouse.containsMouse
                                       ? Theme.m3_secondaryContainer
                                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)
                                border.width: 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    id: editNameRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialSymbol {
                                        icon: "edit"
                                        size: 17
                                        filled: true
                                        color: editNameMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_primary
                                    }
                                    Text {
                                        text: root.tr("تحرير", "Edit")
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: editNameMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                    }
                                }

                                MouseArea {
                                    id: editNameMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: displayNameBox.startEditing()
                                }
                            }

                            // 2) زر "حفظ" (يظهر في وضع التحرير)
                            Rectangle {
                                visible: displayNameBox.editingName
                                height: 46
                                implicitWidth: saveNameRow.implicitWidth + 22
                                enabled: displayNameInput.text.trim() !== ""
                                opacity: enabled ? 1.0 : 0.45
                                radius: saveNameMouse.containsPress ? 12 : 23
                                scale: saveNameMouse.containsPress ? 0.95 : 1.0
                                color: saveNameMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                                border.color: Qt.alpha(Theme.m3_primary, 0.45)
                                border.width: 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    id: saveNameRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialSymbol {
                                        icon: "check"
                                        size: 17
                                        iconWeight: 700
                                        color: saveNameMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                    }
                                    Text {
                                        text: root.tr("حفظ", "Save")
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: saveNameMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                    }
                                }

                                MouseArea {
                                    id: saveNameMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: displayNameBox.commitEditing()
                                }
                            }

                            // 3) زر "إلغاء" (يظهر في وضع التحرير)
                            Rectangle {
                                visible: displayNameBox.editingName
                                width: 46; height: 46
                                radius: cancelNameMouse.containsPress ? 12 : 23
                                scale: cancelNameMouse.containsPress ? 0.93 : 1.0
                                color: cancelNameMouse.containsMouse
                                       ? Qt.alpha(Theme.m3_error, 0.18)
                                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                border.color: Qt.alpha(Theme.m3_error, cancelNameMouse.containsMouse ? 0.45 : 0.25)
                                border.width: 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "close"
                                    size: 18
                                    iconWeight: 600
                                    color: Theme.m3_error
                                }

                                MouseArea {
                                    id: cancelNameMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: displayNameBox.cancelEditing()
                                }
                            }
                        }
                    }
                }

                // اختيار القذيفة الافتراضية الديناميكية (/etc/shells)
                VerticalOptions {
                    title: Translations.t("user_default_shell")
                    icon: "󰆍"
                    options: UserService.availableShells.map(s => s.split("/").pop())
                    values: UserService.availableShells
                    current: UserService.currentShell
                    onPicked: function(v) { UserService.changeShell(UserService.currentUser, v) }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // ب) الأمان وكلمة المرور (Security & Authentication)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("user_security_title")
                cardIcon: "shield_lock"
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                // شبكة ثنائية لأزرار تغيير كلمة المرور والدخول بدون كلمة مرور
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 68; radius: changePassMouse.containsPress ? 13 : 20
                        scale: changePassMouse.containsPress ? 0.96 : 1.0
                        color: changePassMouse.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                        border.color: changePassMouse.containsMouse ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 160 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.fill: parent; anchors.margins: 14; spacing: 12
                            Rectangle {
                                width: 40; height: 40; radius: 13
                                color: Qt.alpha(Theme.m3_secondary, 0.16)
                                MaterialSymbol { anchors.centerIn: parent; icon: "key"; size: 20; filled: true; color: Theme.m3_secondary }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text {
                                    text: Translations.t("user_change_my_password")
                                    font.pixelSize: 13; font.weight: Font.Black
                                    color: Theme.m3_onSurface; elide: Text.ElideRight
                                }
                                Text {
                                    text: root.tr("تحديث كلمة مرور الحساب", "Update login password")
                                    font.pixelSize: 11; color: Theme.m3_onSurfaceVariant; elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            id: changePassMouse
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                passwordDialog.username = UserService.currentUser
                                passwordDialog.isOpen = true
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 68; radius: disablePassMouse.containsPress ? 13 : 20
                        scale: disablePassMouse.containsPress ? 0.96 : 1.0
                        color: disablePassMouse.containsMouse ? Qt.alpha(Theme.m3_tertiaryContainer, 0.7) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                        border.color: disablePassMouse.containsMouse ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 160 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.fill: parent; anchors.margins: 14; spacing: 12
                            Rectangle {
                                width: 40; height: 40; radius: 13
                                color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                MaterialSymbol { anchors.centerIn: parent; icon: "no_encryption"; size: 20; filled: true; color: Theme.m3_tertiary }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text {
                                    text: Translations.t("user_disable_password")
                                    font.pixelSize: 13; font.weight: Font.Black
                                    color: Theme.m3_onSurface; elide: Text.ElideRight
                                }
                                Text {
                                    text: Translations.t("user_disable_password_desc")
                                    font.pixelSize: 11; color: Theme.m3_onSurfaceVariant; elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            id: disablePassMouse
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: UserService.disablePassword(UserService.currentUser)
                        }
                    }
                }

                /*SwitchOption {
                    title: Translations.t("user_auto_lock")
                    description: Translations.t("user_auto_lock_desc")
                    icon: "󰌾"
                    checked: SettingsManager.autoLock
                    onToggled: function(v) { SettingsManager.autoLock = v }
                }*/
            }

            // بطاقة التعرف على الوجه
            FaceSettingsCard { }

            // ═════════════════════════════════════════════════════════════════
            // ج) إدارة حسابات النظام (System User Accounts - Admin Only)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("user_manage_title")
                cardSubtitle: root.tr("إضافة وتعديل الصلاحيات وقفل الحسابات", "Manage system users, sudo privileges, and account locks")
                cardIcon: "manage_accounts"
                cardBadge: String(UserService.userList.length)
                accentColor: Theme.m3_tertiary
                visible: UserService.isAdmin
                contentSpacing: 10

                // شريط الأدوات: زر إضافة مستخدم + حقل بحث + زر تحديث
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    Rectangle {
                        height: 44
                        implicitWidth: addUserBtnRow.implicitWidth + 28
                        radius: addUserBtnMouse.containsPress ? 12 : 22
                        scale: addUserBtnMouse.containsPress ? 0.95 : 1.0
                        color: addUserBtnMouse.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.45)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: addUserBtnRow
                            anchors.centerIn: parent
                            spacing: 7
                            MaterialSymbol {
                                icon: "person_add"
                                size: 18
                                filled: true
                                color: addUserBtnMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                            }
                            Text {
                                text: Translations.t("user_add_new")
                                font.pixelSize: 12; font.weight: Font.Black
                                color: addUserBtnMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                            }
                        }

                        MouseArea {
                            id: addUserBtnMouse
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: addUserDialog.isOpen = true
                        }
                    }

                    // حقل البحث عن المستخدمين
                    Rectangle {
                        Layout.fillWidth: true
                        height: 44; radius: 22
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                        border.color: userSearchInput.activeFocus ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: userSearchInput.activeFocus ? 1.5 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 10
                            spacing: 8

                            MaterialSymbol { icon: "search"; size: 17; color: Theme.m3_onSurfaceVariant }

                            TextInput {
                                id: userSearchInput
                                Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.m3_onSurface
                                font.pixelSize: 12
                                text: root.userSearchFilter
                                onTextChanged: root.userSearchFilter = text

                                Text {
                                    visible: userSearchInput.text.length === 0
                                    text: root.tr("بحث في المستخدمين...", "Filter users...")
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                                    font.pixelSize: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: root.isAr ? undefined : parent.left
                                    anchors.right: root.isAr ? parent.right : undefined
                                }
                            }

                            Rectangle {
                                visible: root.userSearchFilter !== ""
                                width: 24; height: 24; radius: 12
                                color: Qt.alpha(Theme.m3_onSurface, 0.1)
                                MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 14; color: Theme.m3_onSurface }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { userSearchInput.text = ""; root.userSearchFilter = "" }
                                }
                            }
                        }
                    }

                    // زر تحديث القائمة
                    Rectangle {
                        width: 44; height: 44; radius: 22
                        color: refreshUsersMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                        border.width: 1

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "refresh"
                            size: 19
                            color: Theme.m3_onSurfaceVariant
                        }

                        MouseArea {
                            id: refreshUsersMouse
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: UserService.refreshUsers()
                        }
                    }
                }

                // قائمة بطاقات المستخدمين
                Repeater {
                    model: root.filteredUsers
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool isSelf: modelData.name === UserService.currentUser

                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: userItemCol.implicitHeight + 28
                        radius: 22
                        color: isSelf
                            ? Qt.alpha(Theme.m3_primaryContainer, 0.25)
                            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
                        border.color: isSelf
                            ? Qt.alpha(Theme.m3_primary, 0.35)
                            : (modelData.isLocked ? Qt.alpha(Theme.m3_error, 0.35) : Qt.alpha(Theme.m3_outlineVariant, 0.3))
                        border.width: 1

                        ColumnLayout {
                            id: userItemCol
                            anchors.top: parent.top; anchors.left: parent.left
                            anchors.right: parent.right; anchors.margins: 14
                            spacing: 12

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Rectangle {
                                    width: 46; height: 46; radius: 16
                                    color: modelData.isSudo ? Theme.m3_tertiary : Theme.m3_primaryContainer

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.name.charAt(0).toUpperCase()
                                        font.pixelSize: 19; font.weight: Font.Black
                                        color: modelData.isSudo ? Theme.m3_onTertiary : Theme.m3_onPrimaryContainer
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    RowLayout {
                                        spacing: 6
                                        Text {
                                            text: modelData.gecos || modelData.name
                                            font.pixelSize: 15; font.weight: Font.Black
                                            color: Theme.m3_onSurface
                                        }

                                        Rectangle {
                                            visible: isSelf
                                            height: 20; implicitWidth: curBadge.implicitWidth + 12; radius: 10
                                            color: Theme.m3_primary
                                            Text { id: curBadge; anchors.centerIn: parent; text: Translations.t("user_badge_you"); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onPrimary }
                                        }

                                        Rectangle {
                                            visible: modelData.isSudo
                                            height: 20; implicitWidth: sudoBadge.implicitWidth + 12; radius: 10
                                            color: Theme.m3_tertiaryContainer
                                            Text { id: sudoBadge; anchors.centerIn: parent; text: "sudo"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                        }

                                        Rectangle {
                                            visible: modelData.isLocked
                                            height: 20; implicitWidth: lockBadge.implicitWidth + 12; radius: 10
                                            color: Theme.m3_errorContainer
                                            Text { id: lockBadge; anchors.centerIn: parent; text: root.tr("مقفل", "Locked"); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onErrorContainer }
                                        }
                                    }

                                    Text {
                                        text: "@" + modelData.name + " • UID " + modelData.uid + " • " + modelData.shell.split("/").pop()
                                        font.pixelSize: 11; font.weight: Font.Medium
                                        color: Theme.m3_onSurfaceVariant
                                    }
                                }
                            }

                            // صف أزرار إدارة المستخدم (متساوية ومرتبة)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                // 1) تغيير كلمة المرور
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1
                                    height: 38; radius: pu1.containsPress ? 11 : 19
                                    scale: pu1.containsPress ? 0.95 : 1.0
                                    color: pu1.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                    border.color: Qt.alpha(Theme.m3_primary, 0.3); border.width: 1

                                    Behavior on color  { ColorAnimation  { duration: 150 } }
                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        anchors.centerIn: parent; spacing: 6
                                        MaterialSymbol { icon: "key"; size: 15; color: Theme.m3_primary }
                                        Text { text: Translations.t("user_password_btn"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface }
                                    }
                                    MouseArea {
                                        id: pu1; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { passwordDialog.username = modelData.name; passwordDialog.isOpen = true }
                                    }
                                }

                                // 2) منح / سحب صلاحيات Sudo
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1
                                    visible: !isSelf
                                    height: 38; radius: pu2.containsPress ? 11 : 19
                                    scale: pu2.containsPress ? 0.95 : 1.0
                                    color: pu2.containsMouse
                                        ? (modelData.isSudo ? Qt.alpha(Theme.m3_error, 0.18) : Theme.m3_tertiaryContainer)
                                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                    border.color: Qt.alpha(modelData.isSudo ? Theme.m3_error : Theme.m3_tertiary, 0.3); border.width: 1

                                    Behavior on color  { ColorAnimation  { duration: 150 } }
                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        anchors.centerIn: parent; spacing: 6
                                        MaterialSymbol {
                                            icon: modelData.isSudo ? "remove_moderator" : "add_moderator"
                                            size: 15
                                            color: modelData.isSudo ? Theme.m3_error : Theme.m3_tertiary
                                        }
                                        Text {
                                            text: modelData.isSudo ? Translations.t("user_revoke_sudo") : Translations.t("user_grant_sudo_short")
                                            font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                                        }
                                    }
                                    MouseArea {
                                        id: pu2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: UserService.setSudoAccess(modelData.name, !modelData.isSudo)
                                    }
                                }

                                // 3) قفل / فتح الحساب
                                Rectangle {
                                    Layout.preferredWidth: 42
                                    visible: !isSelf
                                    height: 38; radius: puLock.containsPress ? 11 : 19
                                    scale: puLock.containsPress ? 0.92 : 1.0
                                    color: modelData.isLocked
                                        ? Theme.m3_tertiaryContainer
                                        : (puLock.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85))
                                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1

                                    Behavior on color  { ColorAnimation  { duration: 150 } }
                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: modelData.isLocked ? "lock_open" : "lock"
                                        size: 17
                                        color: modelData.isLocked ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    MouseArea {
                                        id: puLock; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: UserService.setUserLocked(modelData.name, !modelData.isLocked)
                                    }
                                }

                                // 4) حذف الحساب
                                Rectangle {
                                    Layout.preferredWidth: 42
                                    visible: !isSelf
                                    height: 38; radius: pu3.containsPress ? 11 : 19
                                    scale: pu3.containsPress ? 0.92 : 1.0
                                    color: pu3.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.12)
                                    border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1

                                    Behavior on color  { ColorAnimation  { duration: 150 } }
                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "delete"
                                        size: 17
                                        color: pu3.containsMouse ? Theme.m3_onError : Theme.m3_error
                                    }
                                    MouseArea {
                                        id: pu3; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            deleteConfirmDialog.username = modelData.name
                                            deleteConfirmDialog.isOpen = true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // د) إجراءات الجلسة والطاقة (Session & Power Actions)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("user_session_title")
                cardSubtitle: root.tr("أزرار إعادة التشغيل وإيقاف التشغيل تتطلب الضغط المطوّل للتأكيد", "Reboot and power off actions require press-and-hold confirmation")
                cardIcon: "power_settings_new"
                accentColor: Theme.m3_error
                contentSpacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 10

                    Repeater {
                        model: [
                            { label: root.tr("قفل", "Lock"),      action: "lock",     icon: "lock",               color: Theme.m3_primary,   hold: false },
                            { label: Translations.t("user_session_logout"),  action: "logout",   icon: "logout",             color: Theme.m3_secondary, hold: false },
                            { label: Translations.t("user_session_suspend"), action: "suspend",  icon: "bedtime",            color: Theme.m3_tertiary,  hold: false },
                            { label: Translations.t("user_session_reboot"),  action: "reboot",   icon: "restart_alt",        color: Theme.m3_error,     hold: true  },
                            { label: Translations.t("user_session_power"),   action: "poweroff", icon: "power_settings_new", color: Theme.m3_error,     hold: true  }
                        ]

                        delegate: Rectangle {
                            id: sessTile
                            required property var modelData
                            property real holdProgress: 0.0

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 78
                            radius: sessMouse.containsPress ? 14 : 22
                            clip: true
                            scale: sessMouse.containsPress ? 0.94 : 1.0

                            color: sessMouse.containsMouse
                                   ? Qt.alpha(modelData.color, 0.18)
                                   : Qt.alpha(modelData.color, 0.09)
                            border.color: Qt.alpha(modelData.color, sessMouse.containsMouse ? 0.48 : 0.22)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            // شريط التقدم التدريجي للضغط المطوّل
                            Rectangle {
                                visible: sessTile.modelData.hold
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: parent.width * sessTile.holdProgress
                                color: Qt.alpha(sessTile.modelData.color, 0.28)
                            }

                            NumberAnimation {
                                id: holdAnim
                                target: sessTile
                                property: "holdProgress"
                                from: 0.0
                                to: 1.0
                                duration: 950
                                onFinished: UserService.runSessionAction(sessTile.modelData.action)
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 6

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 34; height: 34; radius: 12
                                    color: Qt.alpha(sessTile.modelData.color, 0.16)

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: sessTile.modelData.icon
                                        size: 20
                                        filled: true
                                        color: sessTile.modelData.color
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: sessTile.modelData.label
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: sessMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPressed: {
                                    if (sessTile.modelData.hold) {
                                        holdAnim.restart()
                                    }
                                }
                                onReleased: {
                                    if (sessTile.modelData.hold) {
                                        holdAnim.stop()
                                        sessTile.holdProgress = 0.0
                                    }
                                }
                                onCanceled: {
                                    if (sessTile.modelData.hold) {
                                        holdAnim.stop()
                                        sessTile.holdProgress = 0.0
                                    }
                                }
                                onClicked: {
                                    if (!sessTile.modelData.hold) {
                                        UserService.runSessionAction(sessTile.modelData.action)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { height: 24 }
        }
    }
}