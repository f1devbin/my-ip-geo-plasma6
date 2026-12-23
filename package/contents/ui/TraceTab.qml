// My IP & Geo - Tools -> Traceroute: the routers on the way to an IP address or DNS name
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    // The widget (main.qml): its state, functions and theme colours
    property var root

    anchors.fill: parent
    spacing: 6
    visible: root.toolsTab === 3

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Text { text: root.t("Traceroute"); color: root.themeText; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
        Text {
            text: root.traceLoading ? root.t("Tracing…")
                : (root.traceStopped ? root.t("Stopped")
                : (root.traceUpdated !== "" ? root.t("Traced at %1", [root.traceUpdated]) : ""))
            color: root.traceLoading ? root.themeHighlight : (root.traceError !== "" ? root.themeNegative : root.themeSecondary)
            font.pixelSize: 10
        }
    }

    Text {
        text: root.t("Shows each router on the way to an IP address or DNS name, with the round-trip time to each hop.")
        color: root.themeSecondary
        font.pixelSize: 10
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 5
        Controls.TextField {
            id: traceField
            Layout.fillWidth: true
            text: root.traceTarget
            placeholderText: root.t("IP address or DNS name")
            font.pixelSize: 10
            selectByMouse: true
            enabled: !root.traceLoading
            onTextChanged: {
                if (text !== root.traceTarget) root.traceTarget = text
                if (!root.traceLoading) {
                    root.traceError = ""
                    root.traceStopped = false
                }
            }
            onAccepted: { if (!root.traceLoading) root.runTrace() }
        }
        Controls.Button {
            id: traceButton
            text: root.traceLoading ? root.t("Stop") : root.t("Start")
            onClicked: root.traceLoading ? root.stopTrace() : root.runTrace()
        }
    }

    Text {
        visible: root.traceError !== ""
        text: root.traceError
        color: root.themeNegative
        font.pixelSize: 10
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }

    Rectangle {
        id: traceBar
        visible: root.traceLoading
        Layout.fillWidth: true
        Layout.preferredHeight: 3
        radius: 1.5
        color: root.alpha(root.themeText, .08)
        clip: true
        Rectangle {
            id: traceBarFill
            width: traceBar.width * 0.3
            height: traceBar.height
            radius: 1.5
            color: root.themeHighlight
            NumberAnimation on x {
                from: -traceBarFill.width
                to: traceBar.width
                duration: 1400
                loops: Animation.Infinite
                running: traceBar.visible
            }
        }
    }

    Flickable {
        id: traceFlick
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: width
        contentHeight: traceColumn.height
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {
            id: traceScroll
            policy: Controls.ScrollBar.AlwaysOn
            visible: traceFlick.contentHeight > traceFlick.height + 1
        }

        Column {
            id: traceColumn
            width: parent.width - (traceFlick.contentHeight > traceFlick.height + 1 ? traceScroll.width + 4 : 0)
            spacing: 5

            Text {
                visible: !root.traceLoading && root.traceResult === null && root.traceError === ""
                width: traceColumn.width
                text: root.t("Enter an IP address or DNS name to trace the route.")
                color: root.themeSecondary
                font.pixelSize: 10
                wrapMode: Text.Wrap
            }

            // Target, resolved address, hop count, path MTU and how the trace ended
            Rectangle {
                visible: root.traceResult !== null
                width: traceColumn.width
                height: traceSummaryBody.implicitHeight + 20
                radius: 10
                color: root.alpha(root.themeText, 0.04)
                border.width: 1
                border.color: root.alpha(root.themeText, 0.12)

                ColumnLayout {
                    id: traceSummaryBody
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Text {
                            Layout.fillWidth: true
                            text: root.traceResult ? root.traceResult.target : ""
                            color: root.themeText
                            font.pixelSize: 12
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: root.traceResult !== null && root.traceResult.family > 0
                            text: root.traceResult ? "IPv" + root.traceResult.family : ""
                            color: root.themeSecondary
                            font.pixelSize: 9
                        }
                    }
                    Text {
                        visible: root.traceResult !== null && root.traceResult.target !== root.traceResult.resolved
                        Layout.fillWidth: true
                        text: root.traceResult ? "→ " + root.traceResult.resolved : ""
                        color: root.themeSecondary
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: root.alpha(root.themeText, 0.10)
                    }
                    Text {
                        Layout.fillWidth: true
                        text: {
                            if (!root.traceResult) return ""
                            var r = root.traceResult
                            var parts = [root.tn("hop", r.hops.length)]
                            if (r.pmtu > 0) parts.push(root.t("Path MTU") + " " + root.t("%1 bytes", [r.pmtu]))
                            if (r.status === "reached") parts.push(root.t("Destination reached"))
                            else if (r.status === "maxhops") parts.push(root.t("Stopped at the hop limit"))
                            else if (r.status === "timeout") parts.push(root.t("Trace timed out"))
                            else if (r.status === "failed") parts.push(root.t("Failed"))
                            return parts.join(" · ")
                        }
                        color: root.traceResult && root.traceResult.status === "reached" ? root.themePositive
                            : (root.traceResult && (root.traceResult.status === "timeout" || root.traceResult.status === "failed") ? root.themeNegative : root.themeSecondary)
                        font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                }
            }

            // One row per hop: TTL, address, reverse name and round-trip time
            Repeater {
                model: root.traceResult ? root.traceResult.hops : []
                delegate: Rectangle {
                    id: hopRow
                    readonly property var hop: modelData
                    readonly property bool noReply: hop.ip === "*"
                    readonly property bool good: hop.reached === true
                    width: traceColumn.width
                    height: 32
                    radius: 5
                    color: good ? root.alpha(root.themePositive, .12) : (index % 2 ? "transparent" : root.alpha(root.themeText, 0.035))
                    border.width: good ? 1 : 0
                    border.color: root.alpha(root.themePositive, .35)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 8
                        spacing: 7
                        Text {
                            text: hop.ttl
                            Layout.preferredWidth: 18
                            horizontalAlignment: Text.AlignRight
                            color: good ? root.themePositive : root.themeText
                            font.pixelSize: 10
                            font.bold: true
                        }
                        Rectangle {
                            Layout.preferredWidth: 7
                            Layout.preferredHeight: 7
                            radius: 3.5
                            color: noReply ? root.alpha(root.themeText, .30) : (good ? root.themePositive : root.themeHighlight)
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                Layout.fillWidth: true
                                text: hopRow.noReply ? root.t("No reply") : hopRow.hop.ip
                                color: hopRow.noReply ? root.themeSecondary : root.themeText
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: hopRow.hop.name !== "" && !hopRow.noReply
                                Layout.fillWidth: true
                                text: hopRow.hop.name
                                color: root.themeLink
                                font.pixelSize: 9
                                elide: Text.ElideRight
                            }
                        }
                        Text {
                            text: hopRow.hop.rtt >= 0 ? root.fmtMs(hopRow.hop.rtt) + (hopRow.hop.code ? " " + hopRow.hop.code : "") : (hopRow.hop.code ? hopRow.hop.code : "—")
                            color: hopRow.hop.code !== "" ? root.themeNegative : (hopRow.good ? root.themePositive : (hopRow.noReply ? root.themeSecondary : root.themeText))
                            font.pixelSize: 10
                            font.bold: hopRow.good
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }
        }
    }
}
