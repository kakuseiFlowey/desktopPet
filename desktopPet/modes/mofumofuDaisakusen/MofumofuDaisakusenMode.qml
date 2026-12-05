import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property bool active: false
    property int bestScore: 0

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        GridLayout {
            Layout.fillWidth: true
            columns: 2

            Label {
                Layout.fillWidth: true
                text: qsTr("のこり %1 秒").arg(Math.ceil(game.timeRemaining))
                color: "#48675b"
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            Label {
                Layout.fillWidth: true
                text: qsTr("スコア %1").arg(game.score)
                color: "#48675b"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignRight
            }

            Label {
                text: qsTr("成長 %1%").arg(Math.round((game.sizeMultiplier - 1) * 100))
                color: "#68746d"
                font.pixelSize: 13
            }

            Label {
                Layout.fillWidth: true
                text: qsTr("自己ベスト %1").arg(root.bestScore)
                color: "#807e75"
                font.pixelSize: 13
                horizontalAlignment: Text.AlignRight
            }
        }

        MofumofuDaisakusenGame {
            id: game
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 180
            active: root.active
            onScoreChanged: {
                if (score > root.bestScore)
                    root.bestScore = score
            }
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            color: "#68746d"
            font.pixelSize: 12
            text: game.caught
                  ? qsTr("つかまった！ あと%1秒").arg(Math.ceil(game.caughtRemaining))
                  : (game.gameState === "ready"
                     ? qsTr("タップで小ジャンプ、長押しして離すと大ジャンプ")
                     : (game.gameState === "gameOver"
                        ? qsTr("終了！ 今回のスコアは %1").arg(game.score)
                        : qsTr("食べるほど大きくなり、高いレーンに届くよ")))
        }

        PrimaryActionButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(240, root.width - 48)
            Layout.preferredHeight: 48
            visible: game.gameState !== "running"
            enabled: root.active
            text: game.gameState === "gameOver" ? qsTr("もう一度遊ぶ") : qsTr("ゲームスタート")
            onClicked: game.startGame()
        }
    }
}
