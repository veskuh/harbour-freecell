import QtQuick 2.0

Item {
    id: card

    property string rankLabel: "A"
    property string suitSymbol: "\u2660"
    property bool isRed: false
    property bool selected: false
    property bool hinted: false
    property bool lifted: false
    property bool compactHeader: false

    readonly property color inkColor: isRed ? "#C62828" : "#1A1E24"
    readonly property real cornerRadius: Math.max(5, Math.round(width * 0.09))

    // Subtle drop shadow beneath card
    Rectangle {
        x: lifted ? 4 : 2
        y: lifted ? 6 : 2
        width: parent.width
        height: parent.height
        radius: card.cornerRadius
        color: lifted ? "#66000000" : "#38000000"
    }

    // Card face
    Rectangle {
        id: face
        anchors.fill: parent
        radius: card.cornerRadius
        color: selected ? "#FFF8DC" : "#FAF9F5"
        border.width: selected ? 3 : (hinted ? 3 : 1)
        border.color: selected ? "#FFD54F" : (hinted ? "#69F0AE" : "#BFB8A8")

        // Subtle top-to-bottom paper sheen
        Rectangle {
            anchors.fill: parent
            anchors.margins: face.border.width
            radius: Math.max(2, card.cornerRadius - face.border.width)
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#14FFFFFF" }
                GradientStop { position: 1.0; color: "#0C000000" }
            }
        }

        // Top-left header (rank + suit side-by-side so stacked cards remain super legible)
        Row {
            id: topHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: Math.max(3, Math.round(card.height * 0.03))
            anchors.leftMargin: Math.max(4, Math.round(card.width * 0.07))
            anchors.rightMargin: Math.max(4, Math.round(card.width * 0.07))
            spacing: Math.max(2, Math.round(card.width * 0.04))

            Text {
                text: card.rankLabel
                color: card.inkColor
                font.pixelSize: Math.max(14, Math.round(card.width * 0.29))
                font.bold: true
                font.family: "sans-serif"
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                text: card.suitSymbol
                color: card.inkColor
                font.pixelSize: Math.max(13, Math.round(card.width * 0.27))
                font.family: "sans-serif"
                verticalAlignment: Text.AlignVCenter
            }
        }

        // Large center suit pip
        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(card.height * 0.06)
            text: card.suitSymbol
            color: card.inkColor
            opacity: 0.90
            font.pixelSize: Math.max(24, Math.round(card.width * 0.56))
            font.family: "sans-serif"
            visible: !card.compactHeader
        }

        // Bottom-right corner rank (subtle mirror)
        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: Math.max(4, Math.round(card.width * 0.07))
            anchors.bottomMargin: Math.max(2, Math.round(card.height * 0.025))
            text: card.rankLabel
            color: card.inkColor
            opacity: 0.55
            font.pixelSize: Math.max(11, Math.round(card.width * 0.21))
            font.bold: true
            font.family: "sans-serif"
            visible: !card.compactHeader
        }
    }
}
