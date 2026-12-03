import QtQuick

Item {
    id: root

    property bool highCalorie: false

    Image {
        anchors.fill: parent
        source: root.highCalorie
                ? Qt.resolvedUrl("../../assets/aoringo.png")
                : Qt.resolvedUrl("../../assets/apple.png")
        fillMode: Image.PreserveAspectFit
        smooth: true
    }
}
