pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property int score: 0
    property bool newHighScore: false
    property var scoreRanking: []
    property double currentScoreId: -1

    clip: true

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#f0eee6"
        border.color: "#e3dfd3"
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 2

        Image {
            id: petImage

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(root.width * 0.74, root.height * 0.33)
            Layout.preferredHeight: Layout.preferredWidth / 1.5
            Layout.maximumHeight: root.height * 0.22
            source: Qt.resolvedUrl("../../assets/cought.png")
            fillMode: Image.PreserveAspectFit
            mirror: true
            smooth: true
            transformOrigin: Item.Center

            SequentialAnimation {
                id: fluffAnimation

                running: root.visible && root.newHighScore
                loops: Animation.Infinite

                NumberAnimation {
                    target: petImage
                    property: "scale"
                    from: 1
                    to: 1.045
                    duration: 650
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    target: petImage
                    property: "scale"
                    from: 1.045
                    to: 1
                    duration: 650
                    easing.type: Easing.InOutSine
                }

                onStopped: petImage.scale = 1
            }
        }

        Text {
            id: scoreText

            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.preferredHeight: root.height * 0.21
            text: root.score.toString()
            color: "#48675b"
            font.pixelSize: Math.min(64, root.height * 0.19, root.width * 0.18)
            fontSizeMode: Text.Fit
            minimumPixelSize: 18
            font.weight: Font.Bold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            id: highScoreText

            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            visible: root.newHighScore
            text: qsTr("High score!")
            color: "#b87934"
            font.pixelSize: Math.max(12, Math.min(16, root.height * 0.09))
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            id: endComment

            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            text: root.newHighScore
                  ? qsTr("自己ベスト更新！御吉兆！")
                  : qsTr("ナイスジャンプ！")
            color: "#68746d"
            font.pixelSize: Math.max(12, Math.min(16, root.height * 0.09))
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            text: qsTr("過去のジャンプ")
            color: "#48675b"
            font.pixelSize: Math.max(12, Math.min(15, root.height * 0.085))
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumWidth: root.width * 0.84
            Layout.minimumHeight: 0
            spacing: 0

            Repeater {
                model: root.scoreRanking

                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    readonly property bool isCurrentRun: modelData.id === root.currentScoreId

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        Layout.fillWidth: true
                        Layout.preferredWidth: root.width * 0.15
                        Layout.fillHeight: true
                        text: (parent.index + 1) + "."
                        color: "#48675b"
                        font.pixelSize: Math.max(9, Math.min(14, root.height * 0.045))
                        font.weight: parent.isCurrentRun ? Font.Bold : Font.Normal
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.preferredWidth: root.width * 0.27
                        Layout.fillHeight: true
                        text: parent.modelData.score.toString()
                        color: "#48675b"
                        font.pixelSize: Math.max(9, Math.min(14, root.height * 0.045))
                        font.weight: parent.isCurrentRun ? Font.Bold : Font.Normal
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.preferredWidth: root.width * 0.54
                        Layout.fillHeight: true
                        text: parent.modelData.date
                        color: "#68746d"
                        font.pixelSize: Math.max(9, Math.min(13, root.height * 0.042))
                        font.weight: parent.isCurrentRun ? Font.Bold : Font.Normal
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
