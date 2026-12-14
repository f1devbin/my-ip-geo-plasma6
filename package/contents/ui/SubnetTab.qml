// My IP & Geo - Tools -> Subnet: IPv4 subnet calculator
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    // The widget (main.qml): its state, functions and theme colours
    property var root

    anchors.fill: parent
    spacing: 6
    visible: root.toolsTab === 1

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Text { text: "Subnet Calculator"; color: root.themeText; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
        Text { text: "IPv4"; color: root.themeSecondary; font.pixelSize: 9 }
        Controls.Button {
            text: root.subnetCopied ? "Copied" : "Copy"
            icon.name: "edit-copy"
            enabled: root.subnetResult !== null
            onClicked: root.copySubnet()
            Controls.ToolTip.visible: hovered
            Controls.ToolTip.delay: 500
            Controls.ToolTip.text: "Copy the result as text"
        }
    }

    Text {
        text: "The network and host parts of an IPv4 address: network, usable hosts, broadcast, and the same network divided into smaller subnets."
        color: root.themeSecondary
        font.pixelSize: 10
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 5
        Controls.TextField {
            id: subnetField
            Layout.fillWidth: true
            text: root.subnetInput
            placeholderText: "Address, e.g. 192.168.1.10/24"
            font.pixelSize: 10
            selectByMouse: true
            onTextChanged: {
                if (text === root.subnetInput) return
                root.subnetInput = text
                root.updateSubnet()
            }
        }
        Controls.Button {
            text: "Clear"
            enabled: subnetField.text !== ""
            onClicked: root.subnetInput = ""
        }
    }

    Text {
        visible: root.subnetError !== ""
        text: root.subnetError
        color: root.themeNegative
        font.pixelSize: 10
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }

    Flickable {
        id: subnetFlick
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: width
        contentHeight: subnetColumn.height
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {
            id: subnetScroll
            policy: Controls.ScrollBar.AlwaysOn
            visible: subnetFlick.contentHeight > subnetFlick.height + 1
        }

        Column {
            id: subnetColumn
            width: parent.width - (subnetFlick.contentHeight > subnetFlick.height + 1 ? subnetScroll.width + 4 : 0)
            spacing: 8

            // The parsed network: address, mask, range, broadcast, size and type
            Rectangle {
                visible: root.subnetResult !== null
                width: subnetColumn.width
                height: subnetInfoBody.implicitHeight + 20
                radius: 10
                color: root.alpha(root.themeText, 0.04)
                border.width: 1
                border.color: root.alpha(root.themeText, 0.12)

                Column {
                    id: subnetInfoBody
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 4

                    RowLayout {
                        width: parent.width
                        spacing: 8
                        Text {
                            text: root.subnetResult ? root.ipv4Text(root.subnetResult.ip) + "/" + root.subnetResult.prefix : ""
                            color: root.themeHighlight
                            font.pixelSize: 13
                            font.bold: true
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        Text {
                            text: root.subnetResult ? (root.subnetResult.usable === 1 ? "1 usable address"
                                : root.subnetResult.usable + " usable addresses") : ""
                            color: root.themeSecondary
                            font.pixelSize: 10
                        }
                    }
                    Rectangle { width: parent.width; height: 1; color: root.alpha(root.themeText, 0.10) }

                    Repeater {
                        model: root.subnetRows(root.subnetResult)
                        delegate: Item {
                            width: subnetInfoBody.width
                            height: Math.max(infoKey.implicitHeight, infoValue.implicitHeight)
                            Text {
                                id: infoKey
                                width: 78
                                text: modelData.k
                                color: root.themeText
                                opacity: 0.75
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                            Text {
                                id: infoValue
                                anchors.left: infoKey.right
                                anchors.leftMargin: 8
                                anchors.right: parent.right
                                text: modelData.v
                                color: modelData.k === "Binary" ? root.themeSecondary : root.themeText
                                font.pixelSize: modelData.k === "Binary" ? 10 : 12
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }

            Text {
                visible: root.subnetResult !== null && root.subnetResult.prefix === 32
                width: subnetColumn.width
                text: "A /32 is a single address: there is nothing to divide."
                color: root.themeSecondary
                font.pixelSize: 10
                wrapMode: Text.Wrap
            }

            // The same network in equal smaller subnets
            Rectangle {
                visible: root.subnetResult !== null && root.subnetResult.prefix < 32
                width: subnetColumn.width
                height: subnetSplitBody.implicitHeight + 20
                radius: 10
                color: root.alpha(root.themeText, 0.04)
                border.width: 1
                border.color: root.alpha(root.themeText, 0.12)

                Column {
                    id: subnetSplitBody
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 6

                    Text {
                        text: "Divide into subnets"
                        color: root.themeText
                        font.pixelSize: 12
                        font.bold: true
                    }
                    RowLayout {
                        width: parent.width
                        spacing: 6
                        Text { text: "Prefix"; color: root.themeSecondary; font.pixelSize: 10 }
                        Controls.TextField {
                            id: splitPrefixField
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 26
                            text: root.subnetSplitPrefix
                            horizontalAlignment: TextInput.AlignHCenter
                            font.pixelSize: 10
                            selectByMouse: true
                            validator: IntValidator { bottom: 1; top: 32 }
                            onTextChanged: {
                                if (text === root.subnetSplitPrefix) return
                                root.subnetSplitPrefix = text
                                root.splitSubnet()
                            }
                        }
                        Text {
                            text: root.subnetResult ? "of /" + root.subnetResult.prefix + ", up to /32" : ""
                            color: root.themeSecondary
                            font.pixelSize: 10
                            Layout.fillWidth: true
                        }
                    }
                    Text {
                        width: parent.width
                        text: {
                            if (!root.subnetResult) return ""
                            if (!root.subnetSplit) return "Enter a prefix from /" + (root.subnetResult.prefix + 1) + " to /32."
                            var line = root.subnetSplit.count + (root.subnetSplit.count === 1 ? " subnet" : " subnets") +
                                " of /" + root.subnetSplit.prefix
                            if (root.subnetSplit.shown < root.subnetSplit.count) line += " · first " + root.subnetSplit.shown + " shown"
                            return line
                        }
                        color: root.subnetSplit ? root.themeSecondary : root.themeNegative
                        font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }

                    Repeater {
                        model: root.subnetSplit ? root.subnetSplit.subnets : []
                        delegate: Rectangle {
                            // The subnet that contains the address that was typed is highlighted
                            readonly property bool current: root.subnetResult !== null && root.subnetContains(modelData, root.subnetResult.ip)
                            width: subnetSplitBody.width
                            height: 34
                            radius: 6
                            color: current ? root.alpha(root.themeHighlight, 0.16) : root.alpha(root.themeText, 0.035)
                            border.width: 1
                            border.color: current ? root.themeHighlight : root.alpha(root.themeText, 0.10)
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        text: root.ipv4Text(modelData.network) + "/" + modelData.prefix
                                        color: root.themeText
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                    Text {
                                        text: root.ipv4Text(modelData.first) + " – " + root.ipv4Text(modelData.last)
                                        color: root.themeSecondary
                                        font.pixelSize: 9
                                    }
                                }
                                Text {
                                    text: modelData.usable + (modelData.usable === 1 ? " address" : " addresses")
                                    color: root.themeSecondary
                                    font.pixelSize: 9
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
