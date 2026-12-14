// My IP & Geo - Settings: which blocks the main view shows, and the interface language
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    // The widget (main.qml): its state, functions and theme colours
    property var root

    id: settingsPanel
    visible: false
    anchors.fill: parent
    anchors.margins: 12
    radius: 14
    z: 100
    color: root.alpha(root.themeBackground, 1)
    border.width: 1
    border.color: "#ff3030"

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: root.t("Settings")
                color: root.themeText
                font.pixelSize: 16
                font.bold: true
                Layout.fillWidth: true
            }
            Controls.Button {
                text: "×"
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                onClicked: settingsPanel.visible = false
            }
        }

        Text {
            text: root.t("Main view blocks")
            color: root.themeText
            font.pixelSize: 13
            font.bold: true
            Layout.topMargin: 4
        }

        Repeater {
            model: [
                {key: "showSystem", text: root.t("System load (CPU, memory, swap, disk)")},
                {key: "showTraffic", text: root.t("Traffic (totals and current speed)")},
                {key: "showDrives", text: root.t("External drives")}
            ]
            delegate: Controls.CheckBox {
                Layout.fillWidth: true
                checked: root.settings[modelData.key]
                onToggled: root.settings[modelData.key] = checked
                text: modelData.text
                font.pixelSize: 13
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: 4
            text: root.t("The widget height follows the shown blocks and the number of connected drives.")
            color: root.themeText
            opacity: 0.85
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 4
            height: 1
            color: root.alpha(root.themeText, 0.10)
        }

        Text {
            text: root.t("Language")
            color: root.themeText
            font.pixelSize: 13
            font.bold: true
        }

        Controls.ComboBox {
            id: languageBox
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            model: root.languageOptions()
            textRole: "label"
            currentIndex: {
                var options = root.languageOptions()
                var current = root.settings.language || "system"
                for (var i = 0; i < options.length; ++i)
                    if (options[i].code === current) return i
                return 0
            }
            onActivated: root.settings.language = root.languageOptions()[index].code
        }

        Text {
            Layout.fillWidth: true
            text: root.t("The language changes immediately. \"System\" follows the Plasma locale.")
            color: root.themeText
            opacity: 0.85
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }
    }
}
