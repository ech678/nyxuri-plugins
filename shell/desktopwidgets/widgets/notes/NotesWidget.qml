// Fork & Trim: end4-pC modules/ii/background/widgets/notes/NotesWidget.qml
// Wired to plugin-local NotesState singleton and DesktopWidgetState.keyboardFocus.
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.commons
import qs.ui
import qs.commons.i18n
import "../.."

Item {
    id: root

    property var instanceData: null
    property var widgetConfig: ({})
    property bool showSurface: true
    property Item frameItem: null

    property bool editingNote: false
    property string pendingNoteId: ""

    onEditingNoteChanged: DesktopWidgetState.keyboardFocus = root.editingNote
    Component.onDestruction: {
        if (root.editingNote)
            DesktopWidgetState.keyboardFocus = false;
    }

    function openNew() {
        root.pendingNoteId = "";
        noteEditor.text = "";
        root.editingNote = true;
        noteEditor.forceActiveFocus();
    }

    function openEdit(item) {
        root.pendingNoteId = String(item.id || "");
        noteEditor.text = String(item.content || "");
        root.editingNote = true;
        noteEditor.forceActiveFocus();
    }

    function commitEdit() {
        const text = noteEditor.text.trim();
        if (root.pendingNoteId !== "")
            NotesState.updateNote(root.pendingNoteId, text);
        else if (text.length > 0)
            NotesState.addNote(text);
        root.editingNote = false;
        root.pendingNoteId = "";
    }

    implicitWidth: 276
    implicitHeight: 252

    WidgetCard {
        anchors.fill: parent
        showSurface: root.showSurface
        surfaceColor: Appearance.m3colors.m3surfaceContainerHigh
    }

    // List view
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: NexusStyle.padding.large
        spacing: NexusStyle.spacing.small
        visible: !root.editingNote

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: I18n.tr("Notes")
                font.pixelSize: NexusStyle.font.titleLarge
                font.weight: NexusStyle.font.titleWeight
                color: Appearance.m3colors.m3onSurface
            }

            IconButton {
                controlSize: 32
                iconSize: 18
                variant: "tonal"
                iconName: "add"
                tooltipText: I18n.tr("New note")
                onClicked: root.openNew()
            }
        }

        StyledText {
            visible: NotesState.list.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            text: I18n.tr("No notes yet")
            font.pixelSize: NexusStyle.font.bodySmall
            color: Appearance.m3colors.m3onSurfaceVariant
        }

        StyledListView {
            visible: NotesState.list.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: NexusStyle.spacing.extraSmall
            model: NotesState.list

            delegate: Rectangle {
                id: noteRow

                required property var modelData

                width: ListView.view ? ListView.view.width : 240
                height: Math.max(40, noteText.implicitHeight + NexusStyle.padding.small * 2)
                radius: NexusStyle.rounding.medium
                color: Appearance.m3colors.m3surfaceContainerHighest

                StateLayer {
                    anchors.fill: parent
                    layerRadius: NexusStyle.rounding.medium
                    color: Appearance.m3colors.m3onSurface
                    hovered: rowHover.hovered
                    pressed: rowTap.pressed
                }

                HoverHandler {
                    id: rowHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    id: rowTap
                    onTapped: root.openEdit(noteRow.modelData)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: NexusStyle.padding.medium
                    anchors.rightMargin: NexusStyle.padding.extraSmall
                    spacing: NexusStyle.spacing.extraSmall

                    StyledText {
                        id: noteText

                        Layout.fillWidth: true
                        text: noteRow.modelData.content
                        font.pixelSize: NexusStyle.font.bodySmall
                        color: Appearance.m3colors.m3onSurface
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                    }

                    IconButton {
                        controlSize: 28
                        iconSize: 16
                        iconName: "delete"
                        tooltipText: I18n.tr("Delete note")
                        onClicked: NotesState.deleteNote(noteRow.modelData.id)
                    }
                }
            }
        }
    }

    // Inline editor view
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: NexusStyle.padding.large
        spacing: NexusStyle.spacing.small
        visible: root.editingNote

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: root.pendingNoteId !== "" ? I18n.tr("Edit note") : I18n.tr("New note")
                font.pixelSize: NexusStyle.font.titleMedium
                font.weight: NexusStyle.font.titleWeight
                color: Appearance.m3colors.m3onSurface
            }

            IconButton {
                controlSize: 30
                iconSize: 18
                iconName: "close"
                onClicked: root.editingNote = false
            }

            IconButton {
                controlSize: 30
                iconSize: 18
                variant: "filled"
                iconName: "check"
                onClicked: root.commitEdit()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: NexusStyle.rounding.medium
            color: Appearance.m3colors.m3surfaceContainerHighest

            TextEdit {
                id: noteEditor

                anchors.fill: parent
                anchors.margins: NexusStyle.padding.small
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                color: Appearance.m3colors.m3onSurface
                font.family: Fonts.ui
                font.pixelSize: NexusStyle.font.bodyMedium
                Keys.onEscapePressed: root.editingNote = false
            }
        }
    }
}
