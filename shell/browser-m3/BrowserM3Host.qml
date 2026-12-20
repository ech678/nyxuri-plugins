import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Headless service entry point for browser-m3 (kind = "service").
// Watches generated colors.json for palette updates and exposes IPC actions.
Scope {
    id: hostRoot

    readonly property string colorsPath: Paths.generatedHome + "/nyxuri/colors.json"
    property string _lastColorsText: ""

    IpcHandler {
        target: "browser-m3"

        function sync(): string {
            BrowserM3State.syncChrome();
            return "OK";
        }

        function status(): string {
            return JSON.stringify({
                policyAuthorized: BrowserM3State.policyAuthorized,
                chromeExtDir: BrowserM3State.chromeExtDir,
                autoSync: BrowserM3State.autoSync,
                busy: BrowserM3State.busy
            });
        }
    }

    Timer {
        id: syncDebounce

        interval: 250
        repeat: false
        onTriggered: BrowserM3State.syncChrome()
    }

    FileView {
        id: colorsFile

        path: hostRoot.colorsPath
        watchChanges: true
        printErrors: false
        onLoaded: {
            const text = String(colorsFile.text() || "");
            if (text.length === 0 || text === hostRoot._lastColorsText)
                return;
            hostRoot._lastColorsText = text;
            if (BrowserM3State.autoSync)
                syncDebounce.restart();
        }
        onFileChanged: colorsFile.reload()
    }

    Component.onCompleted: {
        BrowserM3State.refreshStatus();
    }

    Component.onDestruction: {
        syncDebounce.stop();
    }
}
