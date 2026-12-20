pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.commons
import qs.services
import qs.commons.i18n

// Runtime state and subprocess bridge for the browser-m3 community plugin.
// All privileged operations (pkexec authorize-chrome-policy.sh) require explicit
// user confirmation in BrowserM3SettingsPage.qml before authorizePolicy() runs.
Singleton {
    id: root

    readonly property string pluginId: "browser-m3"
    readonly property string autoSyncKey: "autoSync"

    readonly property string syncScriptPath: root._localPath(Qt.resolvedUrl("scripts/sync-browser-m3.py"))
    readonly property string authScriptPath: root._localPath(Qt.resolvedUrl("scripts/authorize-chrome-policy.sh"))

    property bool policyAuthorized: false
    property string chromeExtDir: Paths.xdgDataHome + "/nyxuri/chrome-m3-theme"
    property string statusMessage: ""
    property string statusTone: "info"
    readonly property bool busy: syncProcess.running || authProcess.running
    readonly property bool autoSync: Boolean(PluginSettings.value(root.pluginId, root.autoSyncKey, true))

    function _localPath(url) {
        let raw = String(url || "");
        if (raw.startsWith("file://"))
            raw = raw.substring("file://".length);
        try {
            return decodeURIComponent(raw);
        } catch (e) {
            return raw;
        }
    }

    function _scriptEnv() {
        return {
            "HOME": Paths.homeDir,
            "NYXURI_ORIGINAL_CACHE_HOME": Paths.xdgCacheHome,
            "NYXURI_SHELL_GENERATED_HOME": Paths.generatedHome,
            "XDG_CACHE_HOME": Paths.xdgCacheHome,
            "XDG_DATA_HOME": Paths.xdgDataHome,
            "XDG_STATE_HOME": Paths.stateHome
        };
    }

    function _primaryHex() {
        const c = Qt.color(Appearance.m3colors.m3primary);
        if (!c.valid)
            return "#b8c6ed";
        const r = Math.round(Math.max(0, Math.min(1, c.r)) * 255).toString(16).padStart(2, "0");
        const g = Math.round(Math.max(0, Math.min(1, c.g)) * 255).toString(16).padStart(2, "0");
        const b = Math.round(Math.max(0, Math.min(1, c.b)) * 255).toString(16).padStart(2, "0");
        return "#" + r + g + b;
    }

    function setAutoSync(enabled) {
        PluginSettings.setValue(root.pluginId, root.autoSyncKey, Boolean(enabled));
    }

    function refreshStatus() {
        if (statusProcess.running)
            return;
        statusProcess.environment = root._scriptEnv();
        statusProcess.command = ["python3", root.syncScriptPath, "status"];
        statusProcess.running = true;
    }

    function syncChrome() {
        if (syncProcess.running)
            return;
        syncProcess.environment = root._scriptEnv();
        syncProcess.command = ["python3", root.syncScriptPath, "sync-chrome"];
        syncProcess.running = true;
    }

    // Must only be called after explicit user confirmation of the target /etc paths.
    function authorizePolicy() {
        if (authProcess.running)
            return;
        const primaryColor = root._primaryHex();
        authProcess.command = ["pkexec", root.authScriptPath, primaryColor];
        authProcess.running = true;
    }

    Process {
        id: statusProcess

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const info = JSON.parse(this.text);
                    root.policyAuthorized = info.policyAuthorized === true;
                    if (typeof info.chromeExtDir === "string" && info.chromeExtDir.length > 0)
                        root.chromeExtDir = info.chromeExtDir;
                } catch (e) {
                    root.policyAuthorized = false;
                }
            }
        }
    }

    Process {
        id: syncProcess

        onExited: exitCode => {
            root.refreshStatus();
            if (exitCode === 0) {
                root.statusTone = "info";
                root.statusMessage = I18n.tr("Synced Chrome M3 extension palette (takes effect after reloading chrome://extensions or restarting Chrome)");
            } else {
                root.statusTone = "error";
                root.statusMessage = I18n.tr("Failed to sync Chrome M3 extension palette");
            }
        }
    }

    Process {
        id: authProcess

        onExited: exitCode => {
            root.refreshStatus();
            if (exitCode === 0) {
                root.syncChrome();
                root.statusTone = "info";
                root.statusMessage = I18n.tr("Enabled full dynamic policy; set browser theme to Default and restart once");
            } else {
                root.statusTone = "warning";
                root.statusMessage = I18n.tr("Policy authorization cancelled or failed");
            }
        }
    }

    Component.onDestruction: {
        if (statusProcess)
            statusProcess.running = false;
        if (syncProcess)
            syncProcess.running = false;
        if (authProcess)
            authProcess.running = false;
    }
}
