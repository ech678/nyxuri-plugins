import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.commons
import qs.ui
import qs.services
import qs.commons.i18n

// Settings page for browser-m3. Contains no Process / Quickshell.Io calls;
// all subprocess work lives in BrowserM3State.
// Privileged policy authorization always opens an explicit confirmation dialog first.
NexusPageBase {
    id: root

    title: I18n.tr("Browser theme sync")

    // Window contract surface — consumed by ControlCenterWindow.
    readonly property Item searchLeaf: root.flickable
    property var parentModal: null
    property bool presentationActive: false

    Component.onCompleted: BrowserM3State.refreshStatus()
    Component.onDestruction: authConfirmDialog.close()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: NexusStyle.spacing.large

        PreferenceGroup {
            PreferenceToggle {
                icon: "autorenew"
                text: I18n.tr("Auto-sync on palette change")
                subtext: I18n.tr("Automatically regenerate the Chromium theme extension whenever wallpaper colors update")
                checked: BrowserM3State.autoSync
                onToggled: checked => BrowserM3State.setAutoSync(checked)
            }
        }

        PreferenceHeader {
            text: I18n.tr("Chromium browsers")
        }

        ConnectedRect {
            first: true
            last: true
            Layout.fillWidth: true
            implicitHeight: syncColumn.implicitHeight + NexusStyle.padding.medium * 2

            ColumnLayout {
                id: syncColumn

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: NexusStyle.padding.largeIncreased
                anchors.rightMargin: NexusStyle.padding.largeIncreased
                spacing: NexusStyle.padding.small

                SettingsRow {
                    Layout.fillWidth: true
                    iconName: "public"
                    title: I18n.tr("Chromium browser sync (Chrome / Edge / Brave)")
                    supportingText: (BrowserM3State.policyAuthorized ? I18n.tr("Full-color policy: Authorized") : I18n.tr("Full-color policy: Not authorized")) + " · " + BrowserM3State.chromeExtDir

                    trailing: RowLayout {
                        spacing: 8

                        ActionButton {
                            text: I18n.tr("Sync now")
                            filled: true
                            enabled: !BrowserM3State.busy
                            onClicked: BrowserM3State.syncChrome()
                        }

                        ActionButton {
                            text: BrowserM3State.policyAuthorized ? I18n.tr("Authorized") : I18n.tr("Authorize full color")
                            enabled: !BrowserM3State.busy
                            onClicked: authConfirmDialog.open()
                        }
                    }
                }

                InlineStatusBanner {
                    Layout.fillWidth: true
                    visible: BrowserM3State.statusMessage.length > 0
                    tone: BrowserM3State.statusTone
                    message: BrowserM3State.statusMessage
                }
            }
        }

        PreferenceHeader {
            text: I18n.tr("How to use")
        }

        PreferenceGroup {
            PreferenceInfo {
                icon: "extension"
                label: I18n.tr("Unpacked MV3 extension")
                subtext: I18n.tr("Open chrome://extensions, enable Developer mode, and load the extension directory above")
                value: ""
            }

            PreferenceInfo {
                icon: "admin_panel_settings"
                label: I18n.tr("Dynamic policy color (optional)")
                subtext: I18n.tr("Requires one-time pkexec authorization to create user-writable nyxuri-theme.json policy files; set browser theme to Default and restart once")
                value: ""
            }

            PreferenceInfo {
                icon: "local_fire_department"
                label: I18n.tr("Firefox")
                subtext: I18n.tr("Built into Nyxuri Shell — enable firefox_chrome and firefox_content under Theme → Templates")
                value: ""
            }
        }
    }

    MaterialDialog {
        id: authConfirmDialog

        parent: Overlay.overlay
        anchors.centerIn: parent
        implicitWidth: 440
        dialogTitle: I18n.tr("Confirm privileged policy setup")
        messageText: I18n.tr("This will run scripts/authorize-chrome-policy.sh via pkexec (root) to create the following policy files and transfer ownership to your user account so future palette updates need no password:")

        contentComponent: Component {
            ColumnLayout {
                spacing: 4

                StyledText {
                    Layout.fillWidth: true
                    text: "• /etc/opt/chrome/policies/managed/nyxuri-theme.json\n• /etc/opt/edge/policies/managed/nyxuri-theme.json\n• /etc/brave/policies/managed/nyxuri-theme.json\n• /etc/chromium/policies/managed/nyxuri-theme.json"
                    color: Appearance.colors.colOnSurface
                    font.family: Fonts.mono
                    font.pixelSize: NexusStyle.font.bodySmall
                    wrapMode: Text.WrapAnywhere
                }
            }
        }

        actionsComponent: Component {
            RowLayout {
                spacing: 8

                Item {
                    Layout.fillWidth: true
                }

                DialogButton {
                    buttonText: I18n.tr("Cancel")
                    colEnabled: Appearance.colors.colOnSurfaceVariant
                    onClicked: authConfirmDialog.close()
                }

                DialogButton {
                    buttonText: I18n.tr("Authorize with pkexec")
                    onClicked: {
                        authConfirmDialog.close();
                        BrowserM3State.authorizePolicy();
                    }
                }
            }
        }
    }
}
