import QtQuick 2.0
import Sailfish.Silica 1.0
import "pages"

ApplicationWindow {
    initialPage: Component { GamePage {} }
    cover: Qt.resolvedUrl("cover/CoverPage.qml")
    allowedOrientations: Orientation.All

    Connections {
        target: Qt.application
        onStateChanged: {
            game.setPaused(Qt.application.state !== Qt.ApplicationActive)
        }
    }
}
