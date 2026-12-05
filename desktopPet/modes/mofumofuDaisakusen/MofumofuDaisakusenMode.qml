import QtQuick
import QtQuick.Controls.Basic
import QtCore
import QtQuick.Layouts
import "../../components"

Item {
    id: root

    property bool active: false
    property int bestScore: 0
    property int bestScoreAtGameStart: 0
    property bool newHighScore: false
    property var scoreRanking: []
    property double currentScoreId: -1

    Settings {
        id: scoreSettings
        category: "mofumofuDaisakusen"
        property string scoreRankingJson: "[]"
    }

    function sortScoreRanking(entries) {
        entries.sort(function(left, right) {
            return right.score - left.score || right.id - left.id
        })
        return entries.slice(0, 5)
    }

    function loadScoreRanking() {
        var storedRanking
        try {
            storedRanking = JSON.parse(scoreSettings.scoreRankingJson)
        } catch (error) {
            console.error("Failed to parse saved score ranking:", error)
            scoreSettings.scoreRankingJson = "[]"
            return
        }

        if (!Array.isArray(storedRanking)) {
            console.error("Saved score ranking is not a JSON array.")
            scoreSettings.scoreRankingJson = "[]"
            return
        }

        var validEntries = []
        for (var index = 0; index < storedRanking.length; ++index) {
            var entry = storedRanking[index]
            if (!entry || !Number.isInteger(entry.id) || entry.id <= 0
                    || !Number.isInteger(entry.score) || entry.score < 0
                    || typeof entry.date !== "string") {
                console.error("Ignoring invalid saved score ranking entry at index", index)
                continue
            }

            validEntries.push({
                id: entry.id,
                score: entry.score,
                date: entry.date
            })
        }

        root.scoreRanking = sortScoreRanking(validEntries)
        if (root.scoreRanking.length > 0)
            root.bestScore = root.scoreRanking[0].score
        scoreSettings.scoreRankingJson = JSON.stringify(root.scoreRanking)
    }

    function recordScore(finalScore) {
        var id = Date.now()
        var entry = {
            id: id,
            score: finalScore,
            date: Qt.formatDate(new Date(id), "yyyy/MM/dd")
        }
        var updatedRanking = root.scoreRanking.slice(0)
        updatedRanking.push(entry)
        updatedRanking = sortScoreRanking(updatedRanking)

        root.currentScoreId = -1
        for (var index = 0; index < updatedRanking.length; ++index) {
            if (updatedRanking[index].id === id) {
                root.currentScoreId = id
                break
            }
        }

        root.scoreRanking = updatedRanking
        scoreSettings.scoreRankingJson = JSON.stringify(updatedRanking)
    }

    Component.onCompleted: loadScoreRanking()

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            visible: game.gameState !== "gameOver"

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
            visible: gameState !== "gameOver"
            onScoreChanged: {
                if (score > root.bestScore)
                    root.bestScore = score
            }
            onGameStateChanged: {
                if (gameState === "running") {
                    root.bestScoreAtGameStart = root.bestScore
                    root.newHighScore = false
                    root.currentScoreId = -1
                } else if (gameState === "gameOver") {
                    root.newHighScore = score > root.bestScoreAtGameStart
                    root.recordScore(score)
                }
            }
        }

        MofumofuDaisakusenGameOver {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 180
            visible: game.gameState === "gameOver"
            score: game.score
            newHighScore: root.newHighScore
            scoreRanking: root.scoreRanking
            currentScoreId: root.currentScoreId
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            color: "#68746d"
            font.pixelSize: 12
            visible: game.gameState !== "gameOver"
            text: game.caught
                  ? qsTr("あと%1秒もふもふ！（タップでもがく）")
                    .arg(Math.ceil(game.caughtRemaining))
                  : (game.gameState === "ready"
                     ? qsTr("タップで小ジャンプ、長押しして離すと大ジャンプ")
                     : qsTr("食べるほど大きくなり、高いレーンに届くよ"))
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
