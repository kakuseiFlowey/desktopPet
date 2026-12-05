pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property real appleSize: 40
    property real effectSize: appleSize * 2
    property int scoreValue: 0
    property bool greenApple: false
    property int duration: 250
    property real particleTravel: 0.68
    property real scoreRise: 0.18
    property real progress: 0
    readonly property color accentColor: greenApple ? "#82b97b" : "#e68b69"

    width: effectSize
    height: effectSize
    z: 5

    Repeater {
        model: [
            { x: -0.7, y: -0.35 },
            { x: 0.7, y: -0.35 },
            { x: -0.55, y: 0.45 },
            { x: 0.55, y: 0.45 }
        ]

        delegate: Rectangle {
            required property var modelData

            property real dotSize: root.appleSize * 0.1 * (1 - root.progress * 0.35)

            x: root.width * 0.5 + modelData.x * root.appleSize
                        * root.particleTravel * root.progress - width * 0.5
            y: root.height * 0.5 + modelData.y * root.appleSize
                        * root.particleTravel * root.progress - height * 0.5
            width: dotSize
            height: dotSize
            radius: width * 0.5
            color: root.accentColor
            opacity: 1 - root.progress
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.appleSize * (0.24 + root.progress * 0.88)
        height: width
        radius: width * 0.5
        color: "transparent"
        border.color: root.accentColor
        border.width: Math.max(1, root.appleSize * 0.04 * (1 - root.progress))
        opacity: (1 - root.progress) * 0.75
    }

    Text {
        width: root.width
        y: root.height * 0.5 - root.appleSize * 0.68
                - root.appleSize * root.scoreRise * root.progress
        text: "+" + root.scoreValue
        color: "#48675b"
        font.pixelSize: Math.max(12, root.appleSize * 0.3)
        font.weight: Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        opacity: 1 - root.progress
    }

    Component.onCompleted: popAnimation.start()

    SequentialAnimation {
        id: popAnimation

        NumberAnimation {
            target: root
            property: "progress"
            from: 0
            to: 1
            duration: root.duration
            easing.type: Easing.OutCubic
        }

        ScriptAction {
            script: root.destroy()
        }
    }
}
