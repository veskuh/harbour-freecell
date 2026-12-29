import QtQuick 2.0
import QtTest 1.0

Item {
    id: root

    // Mirror of core pure FreeCell helper logic for QML unit tests
    function cardRank(cardId) { return Math.floor(cardId / 4) + 1 }
    function cardSuit(cardId) { return cardId % 4 }
    function cardIsRed(cardId) { var s = cardSuit(cardId); return s === 1 || s === 2 }
    function maxMovable(emptyFreeCells, emptyTableaus, toEmptyTableau) {
        var cols = emptyTableaus
        if (toEmptyTableau && cols > 0) {
            cols -= 1
        }
        return (emptyFreeCells + 1) * (1 << cols)
    }

    function dealMicrosoft(dealNum) {
        var deck = []
        for (var i = 0; i < 52; ++i) deck.push(i)
        var tableaus = [[], [], [], [], [], [], [], []]
        var state = dealNum >>> 0
        var col = 0
        for (var rem = 52; rem > 0; --rem) {
            var aLo = state & 0xFFFF
            var aHi = state >>> 16
            var bLo = 214013 & 0xFFFF
            var bHi = 214013 >>> 16
            var mid = ((aHi * bLo) + (aLo * bHi)) & 0xFFFF
            var prod = (aLo * bLo) + (mid * 65536)
            state = (prod + 2531011) % 2147483648
            var idx = Math.floor(state / 65536) % rem
            var card = deck[idx]
            deck[idx] = deck[rem - 1]
            tableaus[col].push(card)
            col = (col + 1) % 8
        }
        return tableaus
    }

    TestCase {
        name: "FreeCellLogicTest"

        function test_card_encoding() {
            // 0 = AC (black), 1 = AD (red), 2 = AH (red), 3 = AS (black)
            compare(root.cardRank(0), 1)
            compare(root.cardSuit(0), 0)
            compare(root.cardIsRed(0), false)

            compare(root.cardRank(1), 1)
            compare(root.cardIsRed(1), true)

            compare(root.cardRank(51), 13) // KS
            compare(root.cardSuit(51), 3)
            compare(root.cardIsRed(51), false)
        }

        function test_supermove_capacity() {
            compare(root.maxMovable(4, 0, false), 5)
            compare(root.maxMovable(4, 1, false), 10)
            compare(root.maxMovable(4, 1, true), 5)
            compare(root.maxMovable(2, 2, false), 12)
            compare(root.maxMovable(2, 2, true), 6)
            compare(root.maxMovable(0, 0, false), 1)
        }

        function test_microsoft_deal_1() {
            var tabs = root.dealMicrosoft(1)
            compare(tabs.length, 8)
            compare(tabs[0].length, 7)
            compare(tabs[3].length, 7)
            compare(tabs[4].length, 6)
            compare(tabs[7].length, 6)

            // Classic Deal #1 first row is: JD, 2D, 9H, JC, 5D, 7H, 7C, 5H
            // JD = rank 11, suit 1 => (11-1)*4 + 1 = 41
            compare(tabs[0][0], 41)
            // 2D = rank 2, suit 1 => (2-1)*4 + 1 = 5
            compare(tabs[1][0], 5)
            // 9H = rank 9, suit 2 => (9-1)*4 + 2 = 34
            compare(tabs[2][0], 34)
        }
    }
}
