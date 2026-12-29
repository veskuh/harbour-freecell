import QtQuick 2.0
import Sailfish.Silica 1.0

Dialog {
    id: dialog
    allowedOrientations: Orientation.All

    canAccept: dealField.acceptableInput

    onAccepted: {
        var num = parseInt(dealField.text, 10)
        if (!isNaN(num) && num >= 1) {
            game.startDeal(num)
        }
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium

            DialogHeader {
                title: "Choose Deal #"
                acceptText: "Play"
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: "Enter any classic Microsoft FreeCell deal number (1 - 1,000,000)."
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.Wrap
            }

            TextField {
                id: dealField
                width: parent.width
                label: "Deal number"
                placeholderText: "1 - 1000000"
                text: String(game.dealNumber)
                inputMethodHints: Qt.ImhDigitsOnly
                validator: IntValidator { bottom: 1; top: 1000000 }
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: dialog.accept()
            }

            SectionHeader {
                text: "Classic Deals"
            }

            Flow {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                spacing: Theme.paddingMedium

                Button {
                    text: "Deal #1"
                    preferredWidth: Theme.buttonWidthSmall
                    onClicked: {
                        game.startDeal(1)
                        dialog.reject()
                    }
                }
                Button {
                    text: "Deal #617"
                    preferredWidth: Theme.buttonWidthSmall
                    onClicked: {
                        game.startDeal(617)
                        dialog.reject()
                    }
                }
                Button {
                    text: "Deal #1941"
                    preferredWidth: Theme.buttonWidthSmall
                    onClicked: {
                        game.startDeal(1941)
                        dialog.reject()
                    }
                }
                Button {
                    text: "Random"
                    preferredWidth: Theme.buttonWidthSmall
                    onClicked: {
                        game.newRandomDeal()
                        dialog.reject()
                    }
                }
            }
        }
    }
}
