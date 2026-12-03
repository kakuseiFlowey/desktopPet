pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property bool active: false
    property string gameState: "ready"
    property int score: 0
    property real timeRemaining: gameDuration
    property int caloriesEaten: 0
    property real sizeMultiplier: Math.min(1 + caloriesEaten * 0.06, 1.6)
    property real basePetSize: snackSize
    property real petSize: basePetSize * sizeMultiplier
    property real groundY: height - 12
    property real jumpOffset: 0
    property real jumpVelocity: 0
    property bool airborne: false
    property real landingCooldown: 0
    property bool pointerDown: false
    property bool charging: false
    property double pressStartedAt: 0
    property double lastFrameAt: 0
    property real snackSize: Math.max(34, Math.min(54, width * 0.13))
    property var laneSpawnCountdowns: [0, 0, 0]
    property int gameDuration: 60
    property int holdThreshold: 300

    readonly property real gravity: height * 3.2
    readonly property real maximumGrowthReach: basePetSize * 0.6 * 0.88
    readonly property real initialMaximumJumpHeight: maximumGrowthReach + 5
    readonly property real laneTopPadding: 4
    readonly property real upperLaneGap: groundY - basePetSize * 0.88
                                                - laneTopPadding - snackSize * 0.5
    readonly property real lowerLaneGap: initialMaximumJumpHeight + snackSize * 0.38 - 1
    readonly property real middleLaneGap: (upperLaneGap + lowerLaneGap) * 0.5
    readonly property real maximumJumpHeight: {
        var growthRatio = (sizeMultiplier - 1) / 0.6
        var maximumJumpAtMaxSize = Math.max(initialMaximumJumpHeight,
                                             upperLaneGap - maximumGrowthReach
                                             - snackSize * 0.38 + 2)
        return initialMaximumJumpHeight
                + (maximumJumpAtMaxSize - initialMaximumJumpHeight) * growthRatio
    }
    property var lanes: [
        { score: 10, calories: 1, spawnInterval: 0.62, spawnJitter: 0.18, green: false },
        { score: 20, calories: 2, spawnInterval: 1.8, spawnJitter: 0.45, green: false },
        { score: 50, calories: 4, spawnInterval: 5.2, spawnJitter: 1.8, green: true }
    ]

    clip: true

    ListModel {
        id: snackModel
    }

    function laneGap(index) {
        if (index === 0)
            return lowerLaneGap
        if (index === 1)
            return middleLaneGap
        return upperLaneGap
    }

    function startGame() {
        if (!active)
            return

        score = 0
        caloriesEaten = 0
        timeRemaining = gameDuration
        jumpOffset = 0
        jumpVelocity = 0
        airborne = false
        landingCooldown = 0
        pointerDown = false
        charging = false
        snackModel.clear()
        laneSpawnCountdowns = [
            nextSpawnDelay(0),
            nextSpawnDelay(1),
            nextSpawnDelay(2)
        ]
        seedLowerLaneSnacks()
        lastFrameAt = Date.now()
        gameState = "running"
    }

    function beginPress() {
        if (gameState !== "running" || airborne || landingCooldown > 0)
            return

        pointerDown = true
        charging = false
        pressStartedAt = Date.now()
    }

    function releasePress() {
        if (!pointerDown)
            return

        var heldDuration = Date.now() - pressStartedAt
        pointerDown = false
        startJump(heldDuration >= holdThreshold)
    }

    function cancelPress() {
        pointerDown = false
        charging = false
    }

    function startJump(bigJump) {
        if (gameState !== "running" || airborne || landingCooldown > 0)
            return

        charging = false
        airborne = true

        var targetHeight = maximumJumpHeight * (bigJump ? 1 : 0.52)
        jumpVelocity = Math.sqrt(2 * gravity * targetHeight)
    }

    function laneReachable(index) {
        var growthReach = (petSize - basePetSize) * 0.88
        return maximumJumpHeight + growthReach + snackSize * 0.38 >= laneGap(index)
    }

    function nextSpawnDelay(index) {
        var lane = lanes[index]
        return lane.spawnInterval + (Math.random() * 2 - 1) * lane.spawnJitter
    }

    function spawnSnack(index, xPosition) {
        snackModel.append({
            posX: xPosition,
            laneIndex: index,
            green: lanes[index].green
        })
    }

    function seedLowerLaneSnacks() {
        var availableSpace = Math.max(0, width - snackSize)
        var spacing = availableSpace * 0.34
        var startX = Math.random() * (availableSpace - spacing * 2)
        for (var i = 0; i < 3; ++i)
            spawnSnack(0, startX + spacing * i)
    }

    function snackYForLane(index) {
        return groundY - basePetSize * 0.88 - laneGap(index) - snackSize * 0.5
    }

    function overlapsPet(snackX, laneIndex) {
        var petLeft = width * 0.5 - petSize * 0.34
        var petRight = width * 0.5 + petSize * 0.34
        var petTop = groundY - jumpOffset - petSize * 0.88
        var petBottom = groundY - jumpOffset - petSize * 0.16
        var snackY = snackYForLane(laneIndex)
        var snackLeft = snackX + snackSize * 0.18
        var snackRight = snackX + snackSize * 0.82
        var snackTop = snackY + snackSize * 0.12
        var snackBottom = snackY + snackSize * 0.88

        return petLeft < snackRight && petRight > snackLeft
                && petTop < snackBottom && petBottom > snackTop
    }

    function catchSnack(laneIndex) {
        var lane = lanes[laneIndex]
        score += lane.score
        caloriesEaten += lane.calories
    }

    function finishGame() {
        gameState = "gameOver"
        snackModel.clear()
        pointerDown = false
        charging = false
        airborne = false
        jumpOffset = 0
        jumpVelocity = 0
        landingCooldown = 0
    }

    function advanceFrame() {
        var now = Date.now()
        if (lastFrameAt === 0) {
            lastFrameAt = now
            return
        }

        var delta = Math.min((now - lastFrameAt) / 1000, 0.05)
        lastFrameAt = now
        timeRemaining = Math.max(0, timeRemaining - delta)
        if (timeRemaining <= 0) {
            finishGame()
            return
        }

        if (pointerDown && now - pressStartedAt >= holdThreshold)
            charging = true

        if (airborne) {
            jumpOffset += jumpVelocity * delta
            jumpVelocity -= gravity * delta
            if (jumpOffset <= 0 && jumpVelocity < 0) {
                jumpOffset = 0
                jumpVelocity = 0
                airborne = false
                landingCooldown = 0.25
            }
        } else if (landingCooldown > 0) {
            landingCooldown = Math.max(0, landingCooldown - delta)
        }

        for (var snackIndex = snackModel.count - 1; snackIndex >= 0; --snackIndex) {
            var snack = snackModel.get(snackIndex)
            var nextX = snack.posX + width * 0.55 * delta
            snackModel.setProperty(snackIndex, "posX", nextX)
            if (overlapsPet(nextX, snack.laneIndex)) {
                catchSnack(snack.laneIndex)
                snackModel.remove(snackIndex)
            } else if (nextX > width) {
                snackModel.remove(snackIndex)
            }
        }

        var countdowns = laneSpawnCountdowns.slice(0)
        for (var laneIndex = 0; laneIndex < lanes.length; ++laneIndex) {
            if (!laneReachable(laneIndex))
                continue

            countdowns[laneIndex] -= delta
            if (countdowns[laneIndex] <= 0) {
                spawnSnack(laneIndex, -snackSize)
                countdowns[laneIndex] = nextSpawnDelay(laneIndex)
            }
        }
        laneSpawnCountdowns = countdowns
    }

    onActiveChanged: {
        if (active) {
            lastFrameAt = Date.now()
        } else {
            pointerDown = false
            charging = false
            lastFrameAt = 0
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#f0eee6"
        border.color: "#e3dfd3"
    }

    Repeater {
        model: root.lanes

        delegate: Rectangle {
            required property var modelData
            required property int index

            x: 14
            width: root.width - 28
            y: root.groundY - root.basePetSize * 0.88 - root.laneGap(index)
            height: 1
            color: root.laneReachable(index) ? "#c9d7cb" : "#e2ddd2"
        }
    }

    Repeater {
        model: snackModel

        delegate: Item {
            required property real posX
            required property int laneIndex
            required property bool green

            x: posX
            y: root.snackYForLane(laneIndex)
            width: root.snackSize
            height: root.snackSize

            Snack {
                anchors.fill: parent
                highCalorie: parent.green
            }
        }
    }

    Image {
        id: petImage
        source: root.charging
                ? Qt.resolvedUrl("../../assets/prejump.png")
                : (root.airborne ? Qt.resolvedUrl("../../assets/jump.png")
                                 : (root.landingCooldown > 0
                                    ? Qt.resolvedUrl("../../assets/watch.png")
                                    : Qt.resolvedUrl("../../assets/quail.png")))
        x: (root.width - width) / 2
        y: root.groundY - root.jumpOffset - height
        width: root.petSize * 1.25
        height: root.petSize
        fillMode: Image.PreserveAspectFit
        mirror: true
        smooth: true

        MouseArea {
            anchors.fill: parent
            enabled: root.gameState === "running" && root.active
            onPressed: root.beginPress()
            onReleased: root.releasePress()
            onCanceled: root.cancelPress()
        }
    }

    Rectangle {
        x: 12
        y: root.groundY
        width: root.width - 24
        height: 3
        radius: 2
        color: "#bcb5a5"
    }

    Timer {
        interval: 16
        repeat: true
        running: root.active && root.gameState === "running"
        onTriggered: root.advanceFrame()
    }
}
