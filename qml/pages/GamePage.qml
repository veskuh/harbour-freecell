import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page
    allowedOrientations: Orientation.All

    readonly property int zoneFreeCell: 0
    readonly property int zoneFoundation: 1
    readonly property int zoneTableau: 2

    readonly property bool isLandscape: width > height

    // Selection state for tap-to-move
    property int selZone: -1
    property int selIndex: -1
    property int selCardIndex: -1

    // Drag-and-drop state
    property bool dragActive: false
    property int dragSrcZone: -1
    property int dragSrcIndex: -1
    property int dragSrcCardIndex: -1
    property real dragX: 0
    property real dragY: 0
    property real dragOffsetX: 0
    property real dragOffsetY: 0
    property var dragCards: []
    property int hoverZone: -1
    property int hoverIndex: -1

    function clearSelection() {
        selZone = -1
        selIndex = -1
        selCardIndex = -1
    }

    function clearDrag() {
        dragActive = false
        dragSrcZone = -1
        dragSrcIndex = -1
        dragSrcCardIndex = -1
        dragCards = []
        hoverZone = -1
        hoverIndex = -1
    }

    function isCardSelected(zone, index, cardIndex) {
        if (selZone !== zone || selIndex !== index) {
            return false
        }
        if (zone === zoneTableau) {
            return cardIndex >= selCardIndex
        }
        return true
    }

    function isCardBeingDragged(zone, index, cardIndex) {
        if (!dragActive || dragSrcZone !== zone || dragSrcIndex !== index) {
            return false
        }
        if (zone === zoneTableau) {
            return cardIndex >= dragSrcCardIndex
        }
        return true
    }

    function isCardHinted(zone, index, cardIndex) {
        if (game.hintSourceZone === zone && game.hintSourceIndex === index) {
            if (zone === zoneTableau) {
                return cardIndex >= game.hintSourceCardIndex
            }
            return true
        }
        return false
    }

    function isSlotHintDest(zone, index) {
        return game.hintDestZone === zone && game.hintDestIndex === index
    }

    function isSlotHoverDest(zone, index) {
        return dragActive && hoverZone === zone && hoverIndex === index
    }

    function handleCardTap(zone, index, cardIndex) {
        if (game.won) {
            return
        }
        // Tapping the already-selected card again performs Smart Move
        if (selZone === zone && selIndex === index
                && (zone !== zoneTableau || selCardIndex === cardIndex)) {
            game.smartMove(zone, index, cardIndex)
            clearSelection()
            return
        }

        // If another card/stack is selected, try moving it onto this destination
        if (selZone !== -1 && game.canMove(selZone, selIndex, selCardIndex, zone, index)) {
            game.moveCards(selZone, selIndex, selCardIndex, zone, index)
            clearSelection()
            return
        }

        // Otherwise select this card/stack if movable
        if (zone === zoneFreeCell) {
            selZone = zone
            selIndex = index
            selCardIndex = 0
        } else if (zone === zoneTableau && game.isMovableStack(index, cardIndex)) {
            selZone = zone
            selIndex = index
            selCardIndex = cardIndex
        } else {
            clearSelection()
        }
    }

    function handleSlotTap(zone, index) {
        if (game.won) {
            return
        }
        if (selZone !== -1 && game.canMove(selZone, selIndex, selCardIndex, zone, index)) {
            game.moveCards(selZone, selIndex, selCardIndex, zone, index)
            clearSelection()
        } else {
            clearSelection()
        }
    }

    function collectMovingCards(zone, index, cardIndex) {
        if (zone === zoneFreeCell) {
            var fc = game.freeCells[index]
            return (fc && fc.id >= 0) ? [fc] : []
        }
        if (zone === zoneTableau) {
            var col = game.tableaus[index]
            if (!col || cardIndex < 0 || cardIndex >= col.length) {
                return []
            }
            var out = []
            for (var i = cardIndex; i < col.length; ++i) {
                out.push(col[i])
            }
            return out
        }
        return []
    }

    function updateDropTarget() {
        if (!dragActive) {
            hoverZone = -1
            hoverIndex = -1
            return
        }
        var cx = dragX + boardArea.cardWidth / 2
        var cy = dragY + boardArea.cardHeight / 2
        var bestZone = -1
        var bestIndex = -1
        var bestDist = 1e12
        var padX = boardArea.cardWidth * 0.45
        var padY = boardArea.cardHeight * 0.45

        // Check FreeCells
        for (var fc = 0; fc < 4; ++fc) {
            if (!game.canMove(dragSrcZone, dragSrcIndex, dragSrcCardIndex, zoneFreeCell, fc)) {
                continue
            }
            var fx = boardArea.freeCellX(fc)
            var fy = boardArea.topRowY
            if (cx >= fx - padX && cx <= fx + boardArea.cardWidth + padX
                    && cy >= fy - padY && cy <= fy + boardArea.cardHeight + padY) {
                var dx = cx - (fx + boardArea.cardWidth / 2)
                var dy = cy - (fy + boardArea.cardHeight / 2)
                var d = dx * dx + dy * dy
                if (d < bestDist) {
                    bestDist = d
                    bestZone = zoneFreeCell
                    bestIndex = fc
                }
            }
        }

        // Check Foundations
        for (var f = 0; f < 4; ++f) {
            if (!game.canMove(dragSrcZone, dragSrcIndex, dragSrcCardIndex, zoneFoundation, f)) {
                continue
            }
            var fnx = boardArea.foundationX(f)
            var fny = boardArea.topRowY
            if (cx >= fnx - padX && cx <= fnx + boardArea.cardWidth + padX
                    && cy >= fny - padY && cy <= fny + boardArea.cardHeight + padY) {
                var dx2 = cx - (fnx + boardArea.cardWidth / 2)
                var dy2 = cy - (fny + boardArea.cardHeight / 2)
                var d2 = dx2 * dx2 + dy2 * dy2
                if (d2 < bestDist) {
                    bestDist = d2
                    bestZone = zoneFoundation
                    bestIndex = f
                }
            }
        }

        // Check Tableaus
        for (var c = 0; c < 8; ++c) {
            if (!game.canMove(dragSrcZone, dragSrcIndex, dragSrcCardIndex, zoneTableau, c)) {
                continue
            }
            var tx = boardArea.tableauX(c)
            var ty = boardArea.tableauTopY
            var colCards = game.tableaus[c]
            var step = boardArea.tableauStep(colCards ? colCards.length : 0)
            var targetY = ty + (colCards && colCards.length > 0 ? (colCards.length - 1) * step : 0)
            if (cx >= tx - padX && cx <= tx + boardArea.cardWidth + padX
                    && cy >= ty - padY && cy <= boardArea.tableauBottomY + padY) {
                var dx3 = cx - (tx + boardArea.cardWidth / 2)
                var dy3 = cy - (targetY + boardArea.cardHeight / 2)
                var d3 = dx3 * dx3 + dy3 * dy3
                if (d3 < bestDist) {
                    bestDist = d3
                    bestZone = zoneTableau
                    bestIndex = c
                }
            }
        }

        hoverZone = bestZone
        hoverIndex = bestIndex
    }

    Connections {
        target: game
        onBoardChanged: {
            clearSelection()
            clearDrag()
        }
    }

    // Classic green felt table background
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#1A5F3A" }
            GradientStop { position: 0.45; color: "#144E2F" }
            GradientStop { position: 1.0; color: "#0B321D" }
        }

        // Subtle gold casino rail inset line
        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            color: "transparent"
            border.width: 1
            border.color: "#22D4AF37"
            radius: 10
        }
    }

    SilicaFlickable {
        id: flickable
        anchors.fill: parent
        contentWidth: width
        contentHeight: height
        interactive: !page.dragActive

        PullDownMenu {
            backgroundColor: "#0D3821"
            highlightColor: "#FFD54F"

            MenuItem {
                text: "Statistics & Options"
                onClicked: pageStack.push(Qt.resolvedUrl("StatsPage.qml"))
            }
            MenuItem {
                text: "Choose Deal #"
                onClicked: pageStack.push(Qt.resolvedUrl("SelectDealDialog.qml"))
            }
            MenuItem {
                text: "Restart Deal #" + game.dealNumber
                onClicked: game.restartDeal()
            }
            MenuItem {
                text: "New Random Deal"
                onClicked: game.newRandomDeal()
            }
        }

        Item {
            id: boardArea
            width: flickable.width
            height: flickable.height

            readonly property int sideMargin: page.isLandscape ? 16 : 10
            readonly property int colGap: page.isLandscape ? 8 : 5
            readonly property int centerGap: page.isLandscape ? 20 : 12

            readonly property int cardWidth: {
                if (page.isLandscape) {
                    var byW = Math.floor((width - 2 * sideMargin - 7 * colGap) / 8)
                    var byH = Math.floor((height * 0.24) / 1.42)
                    return Math.max(64, Math.min(byW, byH))
                }
                return Math.max(48, Math.floor((width - 2 * sideMargin - 6 * colGap - centerGap) / 8))
            }
            readonly property int cardHeight: Math.round(cardWidth * 1.42)

            readonly property bool inlineCenterHud: page.isLandscape
                && ((width - 2 * sideMargin) - (8 * cardWidth + 6 * colGap) >= 220)

            readonly property int topHudHeight: inlineCenterHud ? 10 : Math.round(Theme.itemSizeExtraSmall * 0.78)
            readonly property int bottomBarHeight: inlineCenterHud ? 12 : Math.round(Theme.itemSizeSmall * 0.92)
            readonly property int topRowY: topHudHeight + (inlineCenterHud ? 6 : 8)
            readonly property int tableauTopY: topRowY + cardHeight + (page.isLandscape ? 14 : 18)
            readonly property int tableauBottomY: height - bottomBarHeight - 8
            readonly property int tableauAvailableHeight: Math.max(cardHeight + 40, tableauBottomY - tableauTopY)

            readonly property int tableauGap: Math.max(4, Math.floor((width - 2 * sideMargin - 8 * cardWidth) / 7))
            readonly property int tableauStartX: Math.floor((width - (8 * cardWidth + 7 * tableauGap)) / 2)

            function freeCellX(i) {
                return sideMargin + i * (cardWidth + colGap)
            }

            function foundationX(i) {
                return width - sideMargin - (4 - i) * cardWidth - (3 - i) * colGap
            }

            function tableauX(c) {
                return tableauStartX + c * (cardWidth + tableauGap)
            }

            function tableauStep(count) {
                if (count <= 1) {
                    return 0
                }
                var ideal = Math.round(cardHeight * 0.30)
                var maxFit = Math.floor((tableauAvailableHeight - cardHeight) / (count - 1))
                return Math.max(18, Math.min(ideal, maxFit))
            }

            // Portrait / narrow-landscape top HUD strip
            Item {
                id: topHudStrip
                visible: !boardArea.inlineCenterHud
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: boardArea.topHudHeight

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: boardArea.sideMargin + 4
                    spacing: 14

                    Rectangle {
                        height: topHudStrip.height * 0.68
                        width: dealLabel.implicitWidth + 20
                        anchors.verticalCenter: parent.verticalCenter
                        radius: height / 2
                        color: "#2A000000"
                        border.width: 1
                        border.color: "#44D4AF37"

                        Text {
                            id: dealLabel
                            anchors.centerIn: parent
                            text: "Deal #" + game.dealNumber
                            color: "#F2E2A8"
                            font.pixelSize: Theme.fontSizeSmall
                            font.bold: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: pageStack.push(Qt.resolvedUrl("SelectDealDialog.qml"))
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Moves: " + game.moveCount
                        color: "#E0F2E7"
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: boardArea.sideMargin + 4
                    text: game.formattedTime
                    color: "#E0F2E7"
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                }
            }

            // Landscape center HUD nestled between FreeCells and Foundations
            Column {
                id: landscapeCenterHud
                visible: boardArea.inlineCenterHud
                x: boardArea.freeCellX(3) + boardArea.cardWidth + 10
                y: boardArea.topRowY
                width: Math.max(180, boardArea.foundationX(0) - x - 10)
                height: boardArea.cardHeight
                spacing: 6

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width, dealLandscapeText.implicitWidth + 24)
                    height: Math.round(Theme.fontSizeSmall * 1.7)
                    radius: height / 2
                    color: "#2A000000"
                    border.width: 1
                    border.color: "#44D4AF37"

                    Text {
                        id: dealLandscapeText
                        anchors.centerIn: parent
                        text: "Deal #" + game.dealNumber
                        color: "#F2E2A8"
                        font.pixelSize: Theme.fontSizeExtraSmall
                        font.bold: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: pageStack.push(Qt.resolvedUrl("SelectDealDialog.qml"))
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 16
                    Text {
                        text: "Moves " + game.moveCount
                        color: "#E0F2E7"
                        font.pixelSize: Theme.fontSizeExtraSmall
                    }
                    Text {
                        text: game.formattedTime
                        color: "#E0F2E7"
                        font.pixelSize: Theme.fontSizeExtraSmall
                        font.bold: true
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10

                    Rectangle {
                        width: 86
                        height: 44
                        radius: 8
                        color: game.canUndo ? "#38000000" : "#18000000"
                        border.width: 1
                        border.color: game.canUndo ? "#66D4AF37" : "#22FFFFFF"

                        Text {
                            anchors.centerIn: parent
                            text: "Undo"
                            color: game.canUndo ? "#FFFFFF" : "#66FFFFFF"
                            font.pixelSize: Theme.fontSizeExtraSmall
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: game.canUndo
                            onClicked: game.undo()
                        }
                    }

                    Rectangle {
                        width: 86
                        height: 44
                        radius: 8
                        color: "#38000000"
                        border.width: 1
                        border.color: "#66D4AF37"

                        Text {
                            anchors.centerIn: parent
                            text: "Hint"
                            color: "#FFFFFF"
                            font.pixelSize: Theme.fontSizeExtraSmall
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: game.requestHint()
                        }
                    }
                }
            }

            // 4 FreeCells (top-left)
            Repeater {
                model: 4
                delegate: Item {
                    id: fcSlot
                    property int slotIndex: index
                    property var cardData: game.freeCells[slotIndex]
                    property bool hasCard: cardData && cardData.id >= 0

                    x: boardArea.freeCellX(slotIndex)
                    y: boardArea.topRowY
                    width: boardArea.cardWidth
                    height: boardArea.cardHeight

                    // Empty FreeCell outline
                    Rectangle {
                        anchors.fill: parent
                        radius: Math.max(5, Math.round(width * 0.09))
                        color: page.isSlotHoverDest(page.zoneFreeCell, fcSlot.slotIndex)
                               ? "#44FFD54F"
                               : (page.isSlotHintDest(page.zoneFreeCell, fcSlot.slotIndex) ? "#3369F0AE" : "#22000000")
                        border.width: (page.isSlotHoverDest(page.zoneFreeCell, fcSlot.slotIndex)
                                       || page.isSlotHintDest(page.zoneFreeCell, fcSlot.slotIndex)) ? 2 : 1
                        border.color: page.isSlotHoverDest(page.zoneFreeCell, fcSlot.slotIndex)
                                      ? "#FFD54F"
                                      : (page.isSlotHintDest(page.zoneFreeCell, fcSlot.slotIndex) ? "#69F0AE" : "#55E8F5E9")

                        Text {
                            anchors.centerIn: parent
                            text: "FREE"
                            color: "#44E8F5E9"
                            font.pixelSize: Math.max(10, Math.round(parent.width * 0.17))
                            font.bold: true
                            visible: !fcSlot.hasCard
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !fcSlot.hasCard
                            onClicked: page.handleSlotTap(page.zoneFreeCell, fcSlot.slotIndex)
                        }
                    }

                    // Card in FreeCell
                    PlayingCard {
                        anchors.fill: parent
                        visible: fcSlot.hasCard
                        opacity: page.isCardBeingDragged(page.zoneFreeCell, fcSlot.slotIndex, 0) ? 0.22 : 1.0
                        rankLabel: fcSlot.hasCard ? fcSlot.cardData.rankLabel : ""
                        suitSymbol: fcSlot.hasCard ? fcSlot.cardData.suitSymbol : ""
                        isRed: fcSlot.hasCard ? fcSlot.cardData.red : false
                        selected: page.isCardSelected(page.zoneFreeCell, fcSlot.slotIndex, 0)
                        hinted: page.isCardHinted(page.zoneFreeCell, fcSlot.slotIndex, 0)

                        MouseArea {
                            anchors.fill: parent
                            enabled: fcSlot.hasCard && !game.won
                            preventStealing: true

                            property real startX: 0
                            property real startY: 0
                            property bool dragging: false

                            onPressed: {
                                startX = mouse.x
                                startY = mouse.y
                                dragging = false
                            }

                            onPositionChanged: {
                                if (!dragging) {
                                    var dx = mouse.x - startX
                                    var dy = mouse.y - startY
                                    if (dx * dx + dy * dy > 144) {
                                        dragging = true
                                        page.clearSelection()
                                        page.dragSrcZone = page.zoneFreeCell
                                        page.dragSrcIndex = fcSlot.slotIndex
                                        page.dragSrcCardIndex = 0
                                        page.dragCards = page.collectMovingCards(page.zoneFreeCell, fcSlot.slotIndex, 0)
                                        page.dragOffsetX = startX
                                        page.dragOffsetY = startY
                                        page.dragActive = true
                                    }
                                }
                                if (dragging) {
                                    var pt = mapToItem(boardArea, mouse.x, mouse.y)
                                    page.dragX = pt.x - page.dragOffsetX
                                    page.dragY = pt.y - page.dragOffsetY
                                    page.updateDropTarget()
                                }
                            }

                            onReleased: {
                                if (dragging) {
                                    if (page.hoverZone !== -1) {
                                        game.moveCards(page.dragSrcZone, page.dragSrcIndex, page.dragSrcCardIndex,
                                                       page.hoverZone, page.hoverIndex)
                                    }
                                    page.clearDrag()
                                    dragging = false
                                } else {
                                    page.handleCardTap(page.zoneFreeCell, fcSlot.slotIndex, 0)
                                }
                            }

                            onCanceled: {
                                if (dragging) {
                                    page.clearDrag()
                                    dragging = false
                                }
                            }
                        }
                    }
                }
            }

            // 4 Foundations (top-right)
            Repeater {
                model: 4
                delegate: Item {
                    id: fndSlot
                    property int slotIndex: index
                    property var cardData: game.foundations[slotIndex]
                    property bool hasCard: cardData && cardData.id >= 0

                    x: boardArea.foundationX(slotIndex)
                    y: boardArea.topRowY
                    width: boardArea.cardWidth
                    height: boardArea.cardHeight

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.max(5, Math.round(width * 0.09))
                        color: page.isSlotHoverDest(page.zoneFoundation, fndSlot.slotIndex)
                               ? "#44FFD54F"
                               : (page.isSlotHintDest(page.zoneFoundation, fndSlot.slotIndex) ? "#3369F0AE" : "#26000000")
                        border.width: (page.isSlotHoverDest(page.zoneFoundation, fndSlot.slotIndex)
                                       || page.isSlotHintDest(page.zoneFoundation, fndSlot.slotIndex)) ? 2 : 1
                        border.color: page.isSlotHoverDest(page.zoneFoundation, fndSlot.slotIndex)
                                      ? "#FFD54F"
                                      : (page.isSlotHintDest(page.zoneFoundation, fndSlot.slotIndex) ? "#69F0AE" : "#77D4AF37")

                        Text {
                            anchors.centerIn: parent
                            text: "A"
                            color: "#55D4AF37"
                            font.pixelSize: Math.max(20, Math.round(parent.width * 0.42))
                            font.bold: true
                            visible: !fndSlot.hasCard
                        }
                    }

                    PlayingCard {
                        anchors.fill: parent
                        visible: fndSlot.hasCard
                        rankLabel: fndSlot.hasCard ? fndSlot.cardData.rankLabel : ""
                        suitSymbol: fndSlot.hasCard ? fndSlot.cardData.suitSymbol : ""
                        isRed: fndSlot.hasCard ? fndSlot.cardData.red : false
                        hinted: page.isSlotHintDest(page.zoneFoundation, fndSlot.slotIndex)
                        selected: page.isSlotHoverDest(page.zoneFoundation, fndSlot.slotIndex)
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: page.handleSlotTap(page.zoneFoundation, fndSlot.slotIndex)
                    }
                }
            }

            // 8 Tableau columns
            Repeater {
                model: 8
                delegate: Item {
                    id: tabCol
                    property int colIndex: index
                    property var cards: game.tableaus[colIndex]
                    property int cardCount: cards ? cards.length : 0
                    property int cardStep: boardArea.tableauStep(cardCount)

                    x: boardArea.tableauX(colIndex)
                    y: boardArea.tableauTopY
                    width: boardArea.cardWidth
                    height: boardArea.tableauAvailableHeight

                    // Empty column placeholder & drop target highlight
                    Rectangle {
                        width: parent.width
                        height: boardArea.cardHeight
                        radius: Math.max(5, Math.round(width * 0.09))
                        color: page.isSlotHoverDest(page.zoneTableau, tabCol.colIndex)
                               ? "#44FFD54F"
                               : (page.isSlotHintDest(page.zoneTableau, tabCol.colIndex) ? "#3369F0AE" : "#16000000")
                        border.width: (page.isSlotHoverDest(page.zoneTableau, tabCol.colIndex)
                                       || page.isSlotHintDest(page.zoneTableau, tabCol.colIndex)) ? 2 : 1
                        border.color: page.isSlotHoverDest(page.zoneTableau, tabCol.colIndex)
                                      ? "#FFD54F"
                                      : (page.isSlotHintDest(page.zoneTableau, tabCol.colIndex) ? "#69F0AE" : "#33E8F5E9")
                        visible: tabCol.cardCount === 0
                    }

                    // Background tap target for the column (handles empty column tap or tapping below bottom card)
                    MouseArea {
                        anchors.fill: parent
                        onClicked: page.handleSlotTap(page.zoneTableau, tabCol.colIndex)
                    }

                    // Stacked cards in this tableau column
                    Repeater {
                        model: tabCol.cardCount
                        delegate: PlayingCard {
                            id: tabCard
                            property int cardIdx: index
                            property var cardData: tabCol.cards[cardIdx]
                            property bool isTopCard: cardIdx === tabCol.cardCount - 1

                            x: 0
                            y: cardIdx * tabCol.cardStep
                            z: cardIdx + 1
                            width: boardArea.cardWidth
                            height: boardArea.cardHeight
                            opacity: page.isCardBeingDragged(page.zoneTableau, tabCol.colIndex, cardIdx) ? 0.22 : 1.0

                            rankLabel: cardData ? cardData.rankLabel : ""
                            suitSymbol: cardData ? cardData.suitSymbol : ""
                            isRed: cardData ? cardData.red : false
                            selected: page.isCardSelected(page.zoneTableau, tabCol.colIndex, cardIdx)
                                      || (isTopCard && page.isSlotHoverDest(page.zoneTableau, tabCol.colIndex))
                            hinted: page.isCardHinted(page.zoneTableau, tabCol.colIndex, cardIdx)
                                    || (isTopCard && page.isSlotHintDest(page.zoneTableau, tabCol.colIndex))

                            MouseArea {
                                // Only cover the visible strip of overlapped cards, or full card for top card
                                x: 0
                                y: 0
                                width: parent.width
                                height: tabCard.isTopCard ? parent.height : Math.max(tabCol.cardStep, 24)
                                enabled: !game.won
                                preventStealing: cardData && cardData.movable

                                property real startX: 0
                                property real startY: 0
                                property bool dragging: false

                                onPressed: {
                                    startX = mouse.x
                                    startY = mouse.y
                                    dragging = false
                                }

                                onPositionChanged: {
                                    if (!cardData || !cardData.movable) {
                                        return
                                    }
                                    if (!dragging) {
                                        var dx = mouse.x - startX
                                        var dy = mouse.y - startY
                                        if (dx * dx + dy * dy > 144) {
                                            dragging = true
                                            page.clearSelection()
                                            page.dragSrcZone = page.zoneTableau
                                            page.dragSrcIndex = tabCol.colIndex
                                            page.dragSrcCardIndex = tabCard.cardIdx
                                            page.dragCards = page.collectMovingCards(page.zoneTableau, tabCol.colIndex, tabCard.cardIdx)
                                            page.dragOffsetX = startX
                                            page.dragOffsetY = startY
                                            page.dragActive = true
                                        }
                                    }
                                    if (dragging) {
                                        var pt = mapToItem(boardArea, mouse.x, mouse.y)
                                        page.dragX = pt.x - page.dragOffsetX
                                        page.dragY = pt.y - page.dragOffsetY
                                        page.updateDropTarget()
                                    }
                                }

                                onReleased: {
                                    if (dragging) {
                                        if (page.hoverZone !== -1) {
                                            game.moveCards(page.dragSrcZone, page.dragSrcIndex, page.dragSrcCardIndex,
                                                           page.hoverZone, page.hoverIndex)
                                        }
                                        page.clearDrag()
                                        dragging = false
                                    } else {
                                        page.handleCardTap(page.zoneTableau, tabCol.colIndex, tabCard.cardIdx)
                                    }
                                }

                                onCanceled: {
                                    if (dragging) {
                                        page.clearDrag()
                                        dragging = false
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Portrait bottom action bar (Undo, Hint, New Deal)
            Rectangle {
                id: bottomBar
                visible: !boardArea.inlineCenterHud
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: boardArea.bottomBarHeight
                color: "#38000000"

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: "#33D4AF37"
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 18

                    Rectangle {
                        width: Math.min(200, Math.round((boardArea.width - 72) / 3))
                        height: bottomBar.height * 0.68
                        radius: 10
                        color: game.canUndo ? "#32FFFFFF" : "#12FFFFFF"
                        border.width: 1
                        border.color: game.canUndo ? "#77D4AF37" : "#22FFFFFF"

                        Text {
                            anchors.centerIn: parent
                            text: "Undo"
                            color: game.canUndo ? "#FFFFFF" : "#66FFFFFF"
                            font.pixelSize: Theme.fontSizeSmall
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: game.canUndo
                            onClicked: game.undo()
                        }
                    }

                    Rectangle {
                        width: Math.min(200, Math.round((boardArea.width - 72) / 3))
                        height: bottomBar.height * 0.68
                        radius: 10
                        color: "#32FFFFFF"
                        border.width: 1
                        border.color: "#77D4AF37"

                        Text {
                            anchors.centerIn: parent
                            text: "Hint"
                            color: "#FFFFFF"
                            font.pixelSize: Theme.fontSizeSmall
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: game.requestHint()
                        }
                    }

                    Rectangle {
                        width: Math.min(200, Math.round((boardArea.width - 72) / 3))
                        height: bottomBar.height * 0.68
                        radius: 10
                        color: "#32FFFFFF"
                        border.width: 1
                        border.color: "#77D4AF37"

                        Text {
                            anchors.centerIn: parent
                            text: "New"
                            color: "#FFFFFF"
                            font.pixelSize: Theme.fontSizeSmall
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: game.newRandomDeal()
                        }
                    }
                }
            }

            // Floating drag-and-drop card stack overlay
            Item {
                id: dragOverlay
                z: 100
                visible: page.dragActive
                x: page.dragX
                y: page.dragY
                width: boardArea.cardWidth
                height: boardArea.cardHeight

                Repeater {
                    model: page.dragCards ? page.dragCards.length : 0
                    delegate: PlayingCard {
                        property var cardData: page.dragCards[index]
                        x: 0
                        y: index * Math.round(boardArea.cardHeight * 0.28)
                        width: boardArea.cardWidth
                        height: boardArea.cardHeight
                        rankLabel: cardData ? cardData.rankLabel : ""
                        suitSymbol: cardData ? cardData.suitSymbol : ""
                        isRed: cardData ? cardData.red : false
                        selected: true
                        lifted: true
                    }
                }
            }

            // Win celebration overlay
            Rectangle {
                id: winOverlay
                z: 200
                anchors.fill: parent
                color: "#99000000"
                visible: game.won

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 48, 560)
                    height: winColumn.implicitHeight + 56
                    radius: 16
                    color: "#EE0F3D24"
                    border.width: 2
                    border.color: "#D4AF37"

                    Column {
                        id: winColumn
                        anchors.centerIn: parent
                        width: parent.width - 40
                        spacing: 20

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "\u2660  You Won!  \u2665"
                            color: "#FFD54F"
                            font.pixelSize: Theme.fontSizeLarge
                            font.bold: true
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Deal #" + game.dealNumber + " solved in " + game.moveCount + " moves (" + game.formattedTime + ")"
                            color: "#E8F5E9"
                            font.pixelSize: Theme.fontSizeSmall
                            wrapMode: Text.Wrap
                            horizontalAlignment: Text.AlignHCenter
                            width: parent.width
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: winColumn.width
                            spacing: 16

                            Button {
                                width: Math.floor((parent.width - parent.spacing) / 2)
                                preferredWidth: width
                                text: "Next Deal"
                                onClicked: game.startDeal(game.dealNumber + 1)
                            }
                            Button {
                                width: Math.floor((parent.width - parent.spacing) / 2)
                                preferredWidth: width
                                text: "Random"
                                onClicked: game.newRandomDeal()
                            }
                        }
                    }
                }
            }
        }
    }
}
