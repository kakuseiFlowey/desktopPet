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
    property real basePetSize: Math.min(width * 0.34, height * 0.34, 138)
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
    property bool hasSnack: false
    property real snackX: 0
    property real snackY: 0
    property real snackSize: Math.max(34, Math.min(54, width * 0.13))
    property bool snackIsGreen: false
    property int snackLane: 0
    property real spawnCountdown: 0
    property int gameDuration: 60
    property int holdThreshold: 300

    readonly property real gravity: height * 3.2
    readonly property real maximumJumpHeight: height
                                                 * Math.min(0.42, 0.18 + (sizeMultiplier - 1) * 0.4)
    property var lanes: [
        { gapRatio: 0.12, score: 10, calories: 1, weight: 5, green: false },
        { gapRatio: 0.23, score: 20, calories: 2, weight: 3, green: false },
        { gapRatio: 0.34, score: 50, calories: 4, weight: 1, green: true }
    ]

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
        hasSnack = false
        spawnCountdown = 0.5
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

    function laneReachable(lane) {
        var growthReach = petSize - basePetSize
        return maximumJumpHeight + growthReach >= height * lane.gapRatio
    }

    function spawnSnack() {
        var candidates = []
        var totalWeight = 0
        for (var i = 0; i < lanes.length; ++i) {
            if (laneReachable(lanes[i])) {
                candidates.push(lanes[i])
                totalWeight += lanes[i].weight
            }
        }

        if (candidates.length === 0)
            return

        var choice = Math.random() * totalWeight
        var lane = candidates[0]
        for (var candidateIndex = 0; candidateIndex < candidates.length; ++candidateIndex) {
            choice -= candidates[candidateIndex].weight
            if (choice < 0) {
                lane = candidates[candidateIndex]
                break
            }
        }

        snackLane = lanes.indexOf(lane)
        snackIsGreen = lane.green
        snackX = -snackSize
        snackY = groundY - basePetSize * 0.88 - snackSize * 0.38
                 - height * lane.gapRatio
        hasSnack = true
    }

    function overlapsPet() {
        var petLeft = width * 0.5 - petSize * 0.34
        var petRight = width * 0.5 + petSize * 0.34
        var petTop = groundY - jumpOffset - petSize * 0.88
        var petBottom = groundY - jumpOffset - petSize * 0.16
        var snackLeft = snackX + snackSize * 0.18
        var snackRight = snackX + snackSize * 0.82
        var snackTop = snackY + snackSize * 0.12
        var snackBottom = snackY + snackSize * 0.88

        return petLeft < snackRight && petRight > snackLeft
                && petTop < snackBottom && petBottom > snackTop
    }

    function catchSnack() {
        var lane = lanes[snackLane]
        score += lane.score
        caloriesEaten += lane.calories
        hasSnack = false
        spawnCountdown = 0.65
    }

    function finishGame() {
        gameState = "gameOver"
        hasSnack = false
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

        if (hasSnack) {
            snackX += width * 0.55 * delta
            if (overlapsPet()) {
                catchSnack()
            } else if (snackX > width) {
                hasSnack = false
                spawnCountdown = 0.65
            }
        } else {
            spawnCountdown -= delta
            if (spawnCountdown <= 0)
                spawnSnack()
        }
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
            y: root.groundY - root.basePetSize * 0.88 - root.snackSize * 0.38
               - root.height * modelData.gapRatio + root.snackSize * 0.5
            height: 1
            color: root.maximumJumpHeight + (root.petSize - root.basePetSize)
                   >= root.height * modelData.gapRatio ? "#c9d7cb" : "#e2ddd2"
        }
    }

    Snack {
        visible: root.hasSnack
        x: root.snackX
        y: root.snackY
        width: root.snackSize
        height: root.snackSize
        highCalorie: root.snackIsGreen
    }

    Image {
        id: petImage
        source: root.charging
                ? Qt.resolvedUrl("../../assets/prejump.png")
                : (root.airborne ? Qt.resolvedUrl("../../assets/jump.png")
                                 : Qt.resolvedUrl("../../assets/quail.png"))
        x: (root.width - width) / 2
        y: root.groundY - root.jumpOffset - height
        width: root.petSize * 1.25
        height: root.petSize
        fillMode: Image.PreserveAspectFit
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
