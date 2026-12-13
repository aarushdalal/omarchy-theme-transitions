import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: pane
    property var manager
    visible: manager.page === "staging"
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 10

    function modeLabel(mode) {
        if (mode === "static") return "Static (Hyprland)"
        if (mode === "mpvpaper") return "Video (MPV VA-API)"
        if (mode === "linux-wallpaperengine") return "Live Engine (WPE)"
        if (mode === "both") return "Both (Poster + Live)"
        return mode || "Static (Hyprland)"
    }

    function paletteLabel(status) {
        if (status === "PASS") return "OLED DARK OK"
        if (status === "WARN_BRIGHT") return "BRIGHT RISK"
        if (status === "WARN_YELLOW_GOLD") return "YELLOW/GOLD RISK"
        if (status === "WARN_BRIGHT_YELLOW_GOLD") return "BRIGHT + GOLD RISK"
        return "PALETTE CHECKED"
    }

    function paletteTint(status) {
        if (status === "PASS") return "#2c5f41"
        if (String(status).indexOf("WARN") === 0) return "#6b4f24"
        return Qt.alpha(manager.fg, 0.14)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Caption {
            Layout.fillWidth: true
            text: "Steam Workshop downloads on /mnt/volume2 appear here automatically. Choose group + playback tier and press GO to generate OLED-dark Aether themes and install."
            opacity: 0.72
            wrapMode: Text.WordWrap
        }
        ActionButton {
            objectName: "we-rescan"
            text: "Rescan 431960"
            enabled: !manager.busy
            onClicked: manager.request({action: "we-rescan"})
        }
    }

    ListView {
        id: stagingList
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 8
        model: manager.weStagingItems
        ScrollBar.vertical: ScrollBar { }

        Column {
            anchors.centerIn: parent
            width: Math.max(0, parent.width - 40)
            spacing: 8
            visible: !manager.weStagingItems.length
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "No pending Workshop wallpapers"
                color: Qt.alpha(manager.fg, 0.85)
                font.pixelSize: 16
                font.weight: Font.Medium
            }
            Caption {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Subscribe to wallpapers in Steam Workshop (installed on /mnt/volume2) and click Rescan 431960 or wait a few seconds."
                opacity: 0.6
                wrapMode: Text.WordWrap
            }
        }

        delegate: Rectangle {
            id: card
            required property var modelData
            required property int index
            width: ListView.view.width
            height: 132
            radius: 10
            color: manager.surface
            border.color: Qt.alpha(manager.fg, 0.12)

            property string editedTitle: modelData.title || modelData.workshop_id
            property string chosenGroup: modelData.suggested_group || ""
            readonly property var modeList: (modelData.available_modes && modelData.available_modes.length) ? modelData.available_modes : ["static"]
            property string chosenMode: {
                var rec = modelData.recommended_backend || "static"
                return modeList.indexOf(rec) >= 0 ? rec : modeList[0]
            }
            readonly property int chosenGroupCount: chosenGroup ? (manager.weGroupCounts[chosenGroup] || 0) : 0
            readonly property bool overCap: chosenGroup && chosenGroupCount >= manager.weMaxGroupSize

            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 186
                    Layout.preferredHeight: 106
                    radius: 8
                    color: "#07080a"
                    clip: true
                    border.color: Qt.alpha(manager.fg, 0.1)
                    Image {
                        anchors.fill: parent
                        source: modelData.preview_uri || ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 6
                        radius: 4
                        color: "#cc07080a"
                        implicitWidth: typeText.implicitWidth + 10
                        implicitHeight: typeText.implicitHeight + 4
                        Caption {
                            id: typeText
                            anchors.centerIn: parent
                            text: String(modelData.asset_type || "unknown").toUpperCase()
                            font.pixelSize: 9
                            font.weight: Font.DemiBold
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Field {
                            Layout.fillWidth: true
                            transparentBackground: true
                            color: manager.fg
                            text: card.editedTitle
                            onEditingFinished: card.editedTitle = text
                        }
                        Rectangle {
                            radius: 5
                            color: Qt.alpha(manager.fg, 0.1)
                            implicitWidth: pendingLbl.implicitWidth + 12
                            implicitHeight: 22
                            Caption { id: pendingLbl; anchors.centerIn: parent; text: "PENDING · ID " + modelData.workshop_id; font.pixelSize: 9 }
                        }
                        Rectangle {
                            radius: 5
                            color: pane.paletteTint(modelData.palette_status)
                            implicitWidth: palLbl.implicitWidth + 12
                            implicitHeight: 22
                            Caption { id: palLbl; anchors.centerIn: parent; text: pane.paletteLabel(modelData.palette_status); font.pixelSize: 9; font.weight: Font.DemiBold }
                        }
                    }

                    Caption {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        opacity: 0.65
                        font.pixelSize: 10
                        text: {
                            var bits = []
                            if (modelData.tags && modelData.tags.length) bits.push("Tags: " + modelData.tags.join(", "))
                            if (modelData.extracted_static_paths && modelData.extracted_static_paths.length) bits.push(modelData.extracted_static_paths.length + " extracted still(s)")
                            if (modelData.extracted_video_path) bits.push("Video ready")
                            if (modelData.palette_metrics && modelData.palette_metrics.mean_luminance !== null)
                                bits.push("Lum " + Math.round(modelData.palette_metrics.mean_luminance * 100) + "% · Gold " + modelData.palette_metrics.yellow_gold_pct + "%")
                            return bits.join("  ·  ")
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Caption { text: "Group:"; opacity: 0.72 }
                        GroupPicker {
                            id: groupPicker
                            groups: manager.availableGroups
                            Layout.preferredWidth: 210
                            Component.onCompleted: setGroup(card.chosenGroup)
                            onGroupEdited: value => card.chosenGroup = value
                        }

                        Caption {
                            visible: card.overCap
                            text: "Group full (" + card.chosenGroupCount + "/" + manager.weMaxGroupSize + ")"
                            color: "#e5c6a7"
                            font.pixelSize: 10
                        }

                        Caption { text: "Tier:"; opacity: 0.72 }
                        ThemedComboBox {
                            id: modeBox
                            Layout.preferredWidth: 168
                            model: card.modeList.map(m => pane.modeLabel(m))
                            currentIndex: Math.max(0, card.modeList.indexOf(card.chosenMode))
                            onActivated: idx => { if (idx >= 0 && idx < card.modeList.length) card.chosenMode = card.modeList[idx] }
                        }

                        Item { Layout.fillWidth: true }

                        ActionButton {
                            text: "Dismiss"
                            quiet: true
                            enabled: !manager.busy
                            onClicked: manager.dismissStaging(modelData.workshop_id)
                        }
                        ActionButton {
                            text: "GO"
                            primary: true
                            enabled: !manager.busy
                            onClicked: manager.commitStaging(modelData.workshop_id, card.chosenGroup, card.editedTitle, card.chosenMode)
                        }
                    }
                }
            }
        }
    }
}
