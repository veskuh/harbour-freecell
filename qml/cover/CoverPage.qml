import QtQuick 2.0
import Sailfish.Silica 1.0

CoverBackground {
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#1A5F3A" }
            GradientStop { position: 1.0; color: "#0A2E1B" }
        }
    }

    // Subtle background suit watermark
    Text {
        anchors.centerIn: parent
        text: "\u2660"
        color: "#18FFFFFF"
        font.pixelSize: parent.width * 0.72
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Theme.paddingLarge
        width: parent.width - 2 * Theme.paddingMedium
        spacing: Theme.paddingSmall

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "FreeCell"
            color: "#FFD54F"
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Deal #" + game.dealNumber
            color: "#FFFFFF"
            font.pixelSize: Theme.fontSizeSmall
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: game.won ? "Solved!" : (game.moveCount + " moves  \u00B7  " + game.formattedTime)
            color: "#C8E6C9"
            font.pixelSize: Theme.fontSizeExtraSmall
        }
    }

    CoverActionList {
        CoverAction {
            iconSource: "image://theme/icon-cover-refresh"
            onTriggered: game.newRandomDeal()
        }
        CoverAction {
            iconSource: "image://theme/icon-cover-previous"
            onTriggered: game.undo()
        }
    }
}
