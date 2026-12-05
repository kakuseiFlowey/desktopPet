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
    property bool caught: false
    property bool caughtFromRight: false
    property real caughtRemaining: 0
    property int caughtTapCount: 0
    property int caughtShakeToken: 0
    property double pressStartedAt: 0
    property double lastFrameAt: 0
    property real snackSize: Math.max(34, Math.min(54, width * 0.13))
    property real handLength: Math.min(width * 0.34, 180)
    property real handThickness: handLength * 0.825
    property real handSpawnCountdown: 0
    property var laneSpawnCountdowns: [0, 0, 0]
    property int gameDuration: 60
    property int holdThreshold: 300
    readonly property int caughtTapsPerSecond: 2
    readonly property real caughtTapTimeReduction: 1
    readonly property var laneSnackSizeMultipliers: ({
        lower: 1.1,
        middle: 1.3,
        upper: 0.9
    })

    readonly property int handSpawnScoreThreshold: 100
    readonly property real gravity: height * 3.2
    readonly property real maximumGrowthReach: basePetSize * 0.6 * 0.88
    readonly property real initialMaximumJumpHeight: maximumGrowthReach + 5
    readonly property real laneTopPadding: 4
    readonly property real upperLaneGap: groundY - basePetSize * 0.88
                                                - laneTopPadding - snackSizeForPosition("upper") * 0.5
    readonly property real lowerLaneGap: initialMaximumJumpHeight
                                                + snackSizeForPosition("lower") * 0.38 - 1
    readonly property real middleLaneGap: (upperLaneGap + lowerLaneGap) * 0.5
    readonly property real maximumJumpHeight: {
        var growthRatio = (sizeMultiplier - 1) / 0.6
        var maximumJumpAtMaxSize = Math.max(initialMaximumJumpHeight,
                                             upperLaneGap - maximumGrowthReach
                                             - snackSizeForPosition("upper") * 0.38 + 2)
        return initialMaximumJumpHeight
                + (maximumJumpAtMaxSize - initialMaximumJumpHeight) * growthRatio
    }
    property var lanes: [
        { position: "lower", score: 10, calories: 1, spawnInterval: 0.62, spawnJitter: 0.18, green: false },
        { position: "middle", score: 20, calories: 2, spawnInterval: 1.8, spawnJitter: 0.45, green: false },
        { position: "upper", score: 50, calories: 4, spawnInterval: 5.2, spawnJitter: 1.8, green: true }
    ]

    clip: true

    ListModel {
        id: snackModel
    }

    ListModel {
        id: handModel
    }

    Component {
        id: snackEatEffectComponent

        SnackEatEffect {}
    }

    function laneGap(index) {
        var position = lanes[index].position
        if (position === "lower")
            return lowerLaneGap
        if (position === "middle")
            return middleLaneGap
        if (position === "upper")
            return upperLaneGap
        throw new Error("Unknown lane position: " + position)
    }

    function snackSizeForLane(index) {
        return snackSizeForPosition(lanes[index].position)
    }

    function snackSizeForPosition(position) {
        var multiplier = laneSnackSizeMultipliers[position]
        if (multiplier === undefined)
            throw new Error("No snack size configured for lane: " + position)
        return snackSize * multiplier
    }

    function laneIndexForPosition(position) {
        for (var index = 0; index < lanes.length; ++index) {
            if (lanes[index].position === position)
                return index
        }

        throw new Error("No lane configured for position: " + position)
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
        caught = false
        caughtFromRight = false
        caughtRemaining = 0
        caughtTapCount = 0
        snackModel.clear()
        handModel.clear()
        handSpawnCountdown = nextHandSpawnDelay()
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
        if (gameState !== "running" || caught || airborne || landingCooldown > 0)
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
        if (gameState !== "running" || caught || airborne || landingCooldown > 0)
            return

        charging = false
        airborne = true

        var targetHeight = maximumJumpHeight * (bigJump ? 1 : 0.52)
        jumpVelocity = Math.sqrt(2 * gravity * targetHeight)
    }

    function laneReachable(index) {
        var growthReach = (petSize - basePetSize) * 0.88
        return maximumJumpHeight + growthReach
                + snackSizeForLane(index) * 0.38 >= laneGap(index)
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
        var lowerLaneIndex = laneIndexForPosition("lower")
        var lowerSnackSize = snackSizeForLane(lowerLaneIndex)
        var availableSpace = Math.max(0, width - lowerSnackSize)
        var spacing = availableSpace * 0.34
        var startX = Math.random() * (availableSpace - spacing * 2)
        for (var i = 0; i < 3; ++i)
            spawnSnack(lowerLaneIndex, startX + spacing * i)
    }

    function snackYForLane(index) {
        return groundY - basePetSize * 0.88 - laneGap(index)
                - snackSizeForLane(index) * 0.5
    }

    function overlapsPet(snackX, laneIndex) {
        var petLeft = width * 0.5 - petSize * 0.34
        var petRight = width * 0.5 + petSize * 0.34
        var petTop = groundY - jumpOffset - petSize * 0.88
        var petBottom = groundY - jumpOffset - petSize * 0.16
        var appleSize = snackSizeForLane(laneIndex)
        var snackY = snackYForLane(laneIndex)
        var snackLeft = snackX + appleSize * 0.18
        var snackRight = snackX + appleSize * 0.82
        var snackTop = snackY + appleSize * 0.12
        var snackBottom = snackY + appleSize * 0.88

        return petLeft < snackRight && petRight > snackLeft
                && petTop < snackBottom && petBottom > snackTop
    }

    function showSnackEatEffect(laneIndex, snackX) {
        var appleSize = snackSizeForLane(laneIndex)
        var effectSize = appleSize * 2
        var effectX = snackX + appleSize * 0.5 - effectSize * 0.5
        var effectY = snackYForLane(laneIndex) + appleSize * 0.5 - effectSize * 0.5
        effectX = Math.max(0, Math.min(width - effectSize, effectX))
        effectY = Math.max(0, Math.min(height - effectSize, effectY))

        var effect = snackEatEffectComponent.createObject(root, {
            x: effectX,
            y: effectY,
            appleSize: appleSize,
            effectSize: effectSize,
            scoreValue: lanes[laneIndex].score,
            greenApple: lanes[laneIndex].green
        })
        if (effect === null)
            console.error("Failed to create snack eat effect: "
                          + snackEatEffectComponent.errorString())
    }

    function catchSnack(laneIndex, snackX) {
        var lane = lanes[laneIndex]
        showSnackEatEffect(laneIndex, snackX)
        score += lane.score
        caloriesEaten += lane.calories
    }

    function nextHandSpawnDelay() {
        return 4 + Math.random() * 3
    }

    function spawnHand() {
        var direction = Math.random() < 0.5 ? -1 : 1
        var minY = Math.max(0, groundY - handThickness - maximumJumpHeight - petSize)
        var maxY = Math.max(0, height - handThickness - 2)
        handModel.append({
            posX: direction > 0 ? -handLength : width,
            posY: minY + Math.random() * Math.max(0, maxY - minY),
            direction: direction
        })
    }

    function overlapsPetWithHand(handX, handY) {
        var petLeft = width * 0.5 - petSize * 0.34
        var petRight = width * 0.5 + petSize * 0.34
        var petTop = groundY - jumpOffset - petSize * 0.70
        var petBottom = groundY - jumpOffset - petSize * 0.04
        var handLeft = handX + handLength * 0.03
        var handRight = handX + handLength * 0.98
        var handTop = handY + handThickness * 0.06
        var handBottom = handY + handThickness * 0.86

        return petLeft < handRight && petRight > handLeft
                && petTop < handBottom && petBottom > handTop
    }

    function catchPet(handDirection) {
        caught = true
        caughtFromRight = handDirection < 0
        caughtRemaining = 4
        caughtTapCount = 0
        pointerDown = false
        charging = false
    }

    function handleCaughtTap() {
        if (gameState !== "running" || !active || !caught)
            return

        caughtTapCount += 1
        caughtShakeToken += 1
        if (caughtTapCount >= caughtTapsPerSecond) {
            caughtTapCount = 0
            caughtRemaining = Math.max(0, caughtRemaining - caughtTapTimeReduction)
            if (caughtRemaining <= 0)
                releaseCaughtPet()
        }
    }

    function releaseCaughtPet() {
        caught = false
        caughtRemaining = 0
        caughtTapCount = 0
        caughtShakeAnimation.stop()
        petImage.rotation = 0
        if (!airborne) {
            jumpOffset = 0
            jumpVelocity = 0
            landingCooldown = 0
        }
    }

    function finishGame() {
        gameState = "gameOver"
        snackModel.clear()
        handModel.clear()
        pointerDown = false
        charging = false
        caught = false
        caughtFromRight = false
        caughtRemaining = 0
        caughtTapCount = 0
        caughtShakeAnimation.stop()
        petImage.rotation = 0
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

        if (caught) {
            caughtRemaining = Math.max(0, caughtRemaining - delta)
            if (caughtRemaining <= 0) {
                releaseCaughtPet()
            }
        } else {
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
        }

        for (var snackIndex = snackModel.count - 1; snackIndex >= 0; --snackIndex) {
            var snack = snackModel.get(snackIndex)
            var nextX = snack.posX + width * 0.55 * delta
            snackModel.setProperty(snackIndex, "posX", nextX)
            if (overlapsPet(nextX, snack.laneIndex)) {
                catchSnack(snack.laneIndex, nextX)
                snackModel.remove(snackIndex)
            } else if (nextX > width) {
                snackModel.remove(snackIndex)
            }
        }

        for (var handIndex = handModel.count - 1; handIndex >= 0; --handIndex) {
            var hand = handModel.get(handIndex)
            var nextHandX = hand.posX + hand.direction * width * 0.42 * delta
            handModel.setProperty(handIndex, "posX", nextHandX)
            if (!caught && overlapsPetWithHand(nextHandX, hand.posY)) {
                catchPet(hand.direction)
                handModel.remove(handIndex)
            } else if ((hand.direction > 0 && nextHandX > width)
                       || (hand.direction < 0 && nextHandX + handLength < 0)) {
                handModel.remove(handIndex)
            }
        }

        if (score >= handSpawnScoreThreshold && handModel.count === 0) {
            handSpawnCountdown -= delta
            if (handSpawnCountdown <= 0) {
                spawnHand()
                handSpawnCountdown = nextHandSpawnDelay()
            }
        }

        var countdowns = laneSpawnCountdowns.slice(0)
        for (var laneIndex = 0; laneIndex < lanes.length; ++laneIndex) {
            if (!laneReachable(laneIndex))
                continue

            countdowns[laneIndex] -= delta
            if (countdowns[laneIndex] <= 0) {
                spawnSnack(laneIndex, -snackSizeForLane(laneIndex))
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

    onCaughtShakeTokenChanged: {
        if (caught)
            caughtShakeAnimation.restart()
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
            width: root.snackSizeForLane(laneIndex)
            height: root.snackSizeForLane(laneIndex)

            Snack {
                anchors.fill: parent
                highCalorie: parent.green
            }
        }
    }

    Image {
        id: petImage
        source: root.caught
                ? Qt.resolvedUrl("../../assets/cought.png")
                : (root.charging
                ? Qt.resolvedUrl("../../assets/prejump.png")
                : (root.airborne ? Qt.resolvedUrl("../../assets/jump.png")
                                 : (root.landingCooldown > 0
                                    ? Qt.resolvedUrl("../../assets/watch.png")
                                    : Qt.resolvedUrl("../../assets/quail.png"))))
        x: (root.width - width) / 2
        y: root.groundY - root.jumpOffset - height
        width: root.petSize * (root.caught ? 1.7 : 1.25)
        height: root.petSize * (root.caught ? 1.7 * 1024 / 1536 : 1)
        fillMode: Image.PreserveAspectFit
        mirror: root.caught ? root.caughtFromRight : true
        smooth: true
        transformOrigin: Item.Center

        SequentialAnimation {
            id: caughtShakeAnimation

            NumberAnimation {
                target: petImage
                property: "rotation"
                from: 0
                to: -2.5
                duration: 30
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: petImage
                property: "rotation"
                from: -2.5
                to: 2.5
                duration: 60
                easing.type: Easing.InOutSine
            }

            NumberAnimation {
                target: petImage
                property: "rotation"
                from: 2.5
                to: 0
                duration: 30
                easing.type: Easing.OutQuad
            }

            onStopped: petImage.rotation = 0
        }
    }

    Repeater {
        model: handModel

        delegate: Item {
            required property real posX
            required property real posY
            required property int direction

            x: posX
            y: posY
            width: root.handLength
            height: root.handThickness

            Image {
                anchors.centerIn: parent
                width: root.handThickness
                height: root.handLength
                source: Qt.resolvedUrl("../../assets/hand.png")
                fillMode: Image.PreserveAspectFit
                mirror: parent.direction < 0
                rotation: parent.direction * 90
                smooth: true
            }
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

    MouseArea {
        anchors.fill: parent
        z: 10
        enabled: root.gameState === "running" && root.active
        onPressed: root.beginPress()
        onReleased: root.releasePress()
        onCanceled: root.cancelPress()
        onClicked: {
            if (root.caught)
                root.handleCaughtTap()
        }
    }

    Timer {
        interval: 16
        repeat: true
        running: root.active && root.gameState === "running"
        onTriggered: root.advanceFrame()
    }
}
