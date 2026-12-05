pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property int score: 0
    property bool newHighScore: false
    property var scoreRanking: []
    property double currentScoreId: -1
    readonly property real rankingTop: endComment.y + endComment.height + 5
    readonly property real rankingRowHeight: Math.max(
                                                 12,
                                                 Math.min(20, (height - rankingTop - 4) / 5))

    clip: true

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#f0eee6"
        border.color: "#e3dfd3"
    }

    Image {
        id: petImage

        x: (root.width - width) * 0.5
        y: root.height * 0.025
        width: Math.min(root.width * 0.74, root.height * 0.36 * 1.5)
        height: width / 1.5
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

        x: root.width * 0.06
        width: root.width * 0.88
        y: root.height * 0.42
        text: root.score.toString()
        color: "#48675b"
        font.pixelSize: Math.min(64, root.height * 0.26, root.width * 0.18)
        fontSizeMode: Text.Fit
        minimumPixelSize: 24
        font.weight: Font.Bold
        horizontalAlignment: Text.AlignHCenter
    }

    Text {
        id: highScoreText

        visible: root.newHighScore
        x: Math.max(8, root.width * 0.5 - scoreText.contentWidth * 0.5
                    - implicitWidth - 8)
        y: Math.max(petImage.y + petImage.height + 4,
                    scoreText.y - implicitHeight - 4)
        text: qsTr("High score!")
        color: "#b87934"
        font.pixelSize: Math.max(12, Math.min(16, root.height * 0.09))
        font.weight: Font.DemiBold
    }

    Text {
        id: endComment

        width: root.width * 0.9
        x: root.width * 0.05
        y: scoreText.y + scoreText.height + 4
        text: root.newHighScore
              ? qsTr("自己ベスト更新！御吉兆！")
              : qsTr("ナイスジャンプ！")
        color: "#68746d"
        font.pixelSize: Math.max(12, Math.min(16, root.height * 0.09))
        horizontalAlignment: Text.AlignHCenter
    }

    Repeater {
        model: root.scoreRanking

        delegate: Item {
            required property var modelData
            required property int index
            readonly property bool isCurrentRun: modelData.id === root.currentScoreId

            x: root.width * 0.08
            y: root.rankingTop + index * root.rankingRowHeight
            width: root.width * 0.84
            height: root.rankingRowHeight

            Text {
                width: parent.width * 0.15
                height: parent.height
                text: (parent.index + 1) + "."
                color: "#48675b"
                font.pixelSize: Math.min(14, parent.height * 0.78)
                font.weight: parent.isCurrentRun ? Font.Bold : Font.Normal
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                x: parent.width * 0.16
                width: parent.width * 0.27
                height: parent.height
                text: parent.modelData.score.toString()
                color: "#48675b"
                font.pixelSize: Math.min(14, parent.height * 0.78)
                font.weight: parent.isCurrentRun ? Font.Bold : Font.Normal
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                x: parent.width * 0.46
                width: parent.width * 0.54
                height: parent.height
                text: parent.modelData.date
                color: "#68746d"
                font.pixelSize: Math.min(13, parent.height * 0.74)
                font.weight: parent.isCurrentRun ? Font.Bold : Font.Normal
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
