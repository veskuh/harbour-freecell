import QtQuick 2.0
import Sailfish.Silica 1.0

Page {
    id: statsPage
    allowedOrientations: Orientation.All

    function formatBestTime(sec) {
        if (sec <= 0) {
            return "--:--"
        }
        var m = Math.floor(sec / 60)
        var s = sec % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    function winRateText() {
        if (game.gamesPlayed <= 0) {
            return "0%"
        }
        return Math.round((game.gamesWon * 100) / game.gamesPlayed) + "%"
    }

    RemorsePopup {
        id: resetRemorse
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: "Reset statistics"
                onClicked: resetRemorse.execute("Resetting statistics", function() {
                    game.resetStats()
                })
            }
        }

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingSmall

            PageHeader {
                title: "Statistics & Options"
            }

            SectionHeader {
                text: "Gameplay"
            }

            TextSwitch {
                text: "Safe auto-move to foundation"
                description: "Automatically move cards to the foundation when no lower opposite-color card still needs them."
                checked: game.autoMoveEnabled
                onClicked: game.autoMoveEnabled = checked
            }

            SectionHeader {
                text: "Statistics"
            }

            DetailItem {
                label: "Games played"
                value: String(game.gamesPlayed)
            }

            DetailItem {
                label: "Games won"
                value: String(game.gamesWon)
            }

            DetailItem {
                label: "Win rate"
                value: statsPage.winRateText()
            }

            DetailItem {
                label: "Current streak"
                value: String(game.currentStreak)
            }

            DetailItem {
                label: "Best streak"
                value: String(game.bestStreak)
            }

            DetailItem {
                label: "Best time"
                value: statsPage.formatBestTime(game.bestTimeSeconds)
            }

            SectionHeader {
                text: "How to Play"
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: "Move all 52 cards to the 4 foundations by suit from Ace to King. "
                      + "Build tableau columns down in alternating colors. "
                      + "Tap a card to select it and tap a destination, double-tap a card for Smart Move, "
                      + "or drag single cards and valid stacks directly."
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.Wrap
            }
        }
    }
}
