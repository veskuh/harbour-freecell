#include "freecellgame.h"

#include <QDateTime>
#include <QSettings>
#include <QString>
#include <algorithm>

FreeCellGame::FreeCellGame(QObject *parent)
    : QObject(parent)
{
    for (int i = 0; i < 4; ++i) {
        m_freeCells[i] = -1;
    }

    m_timer.setInterval(1000);
    connect(&m_timer, &QTimer::timeout, this, &FreeCellGame::onTimerTick);

    loadSettings();
    startDeal(1);
}

QString FreeCellGame::formattedTime() const
{
    int mins = m_elapsedSeconds / 60;
    int secs = m_elapsedSeconds % 60;
    return QStringLiteral("%1:%2")
        .arg(mins, 2, 10, QLatin1Char('0'))
        .arg(secs, 2, 10, QLatin1Char('0'));
}

QString FreeCellGame::rankLabel(int rank)
{
    switch (rank) {
    case 1:  return QStringLiteral("A");
    case 11: return QStringLiteral("J");
    case 12: return QStringLiteral("Q");
    case 13: return QStringLiteral("K");
    default: return QString::number(rank);
    }
}

QString FreeCellGame::suitSymbol(int suit)
{
    switch (suit) {
    case 0:  return QString::fromUtf8("\xE2\x99\xA3"); // ♣
    case 1:  return QString::fromUtf8("\xE2\x99\xA6"); // ♦
    case 2:  return QString::fromUtf8("\xE2\x99\xA5"); // ♥
    case 3:  return QString::fromUtf8("\xE2\x99\xA0"); // ♠
    default: return QString();
    }
}

QVariantMap FreeCellGame::cardToVariantMap(int cardId, bool movable) const
{
    QVariantMap m;
    if (cardId < 0) {
        m.insert(QStringLiteral("id"), -1);
        return m;
    }
    int rank = cardRank(cardId);
    int suit = cardSuit(cardId);
    m.insert(QStringLiteral("id"), cardId);
    m.insert(QStringLiteral("rank"), rank);
    m.insert(QStringLiteral("suit"), suit);
    m.insert(QStringLiteral("red"), cardIsRed(cardId));
    m.insert(QStringLiteral("rankLabel"), rankLabel(rank));
    m.insert(QStringLiteral("suitSymbol"), suitSymbol(suit));
    m.insert(QStringLiteral("movable"), movable);
    return m;
}

QVariantList FreeCellGame::freeCells() const
{
    QVariantList list;
    list.reserve(4);
    for (int i = 0; i < 4; ++i) {
        list.append(cardToVariantMap(m_freeCells[i], m_freeCells[i] >= 0));
    }
    return list;
}

QVariantList FreeCellGame::foundations() const
{
    QVariantList list;
    list.reserve(4);
    for (int i = 0; i < 4; ++i) {
        int top = m_foundations[i].isEmpty() ? -1 : m_foundations[i].last();
        QVariantMap m = cardToVariantMap(top, false);
        m.insert(QStringLiteral("count"), m_foundations[i].size());
        list.append(m);
    }
    return list;
}

QVariantList FreeCellGame::tableaus() const
{
    QVariantList cols;
    cols.reserve(8);
    for (int c = 0; c < 8; ++c) {
        QVariantList colList;
        const QVector<int> &col = m_tableaus[c];
        colList.reserve(col.size());
        for (int r = 0; r < col.size(); ++r) {
            bool movable = isMovableStack(c, r);
            colList.append(cardToVariantMap(col[r], movable));
        }
        cols.append(QVariant::fromValue(colList));
    }
    return cols;
}

void FreeCellGame::setAutoMoveEnabled(bool enabled)
{
    if (m_autoMoveEnabled == enabled) {
        return;
    }
    m_autoMoveEnabled = enabled;
    saveSettings();
    emit settingsChanged();
}

void FreeCellGame::newRandomDeal()
{
    quint64 seed = static_cast<quint64>(QDateTime::currentMSecsSinceEpoch())
                   ^ (static_cast<quint64>(m_dealNumber) * 2654435761ULL);
    int nextDeal = static_cast<int>((seed % 32000ULL) + 1ULL);
    if (nextDeal == m_dealNumber) {
        nextDeal = (nextDeal % 32000) + 1;
    }
    startDeal(nextDeal);
}

void FreeCellGame::startDeal(int dealNum)
{
    if (dealNum < 1) {
        dealNum = 1;
    } else if (dealNum > 1000000) {
        dealNum = 1000000;
    }

    // If abandoning an in-progress unfinished game, streak breaks
    if (m_gameStarted && !m_won && m_moveCount > 0) {
        m_currentStreak = 0;
        saveSettings();
        emit statsChanged();
    }

    m_dealNumber = dealNum;
    m_moveCount = 0;
    m_elapsedSeconds = 0;
    m_nextGroupId = 1;
    m_won = false;
    m_gameStarted = false;
    m_timer.stop();
    m_undoStack.clear();
    clearHint();

    for (int i = 0; i < 4; ++i) {
        m_freeCells[i] = -1;
        m_foundations[i].clear();
    }
    for (int c = 0; c < 8; ++c) {
        m_tableaus[c].clear();
    }

    // Classic Microsoft FreeCell LCG deal algorithm
    QVector<int> deck(52);
    for (int i = 0; i < 52; ++i) {
        deck[i] = i;
    }

    quint32 state = static_cast<quint32>(dealNum);
    int col = 0;
    for (int remaining = 52; remaining > 0; --remaining) {
        state = (state * 214013U + 2531011U) & 0x7FFFFFFFU;
        int idx = static_cast<int>((state >> 16) % static_cast<quint32>(remaining));
        int card = deck[idx];
        deck[idx] = deck[remaining - 1];
        m_tableaus[col].append(card);
        col = (col + 1) % 8;
    }

    ++m_boardRevision;
    emit boardChanged();
    emit gameStateChanged();
    emit timerChanged();
}

void FreeCellGame::restartDeal()
{
    startDeal(m_dealNumber);
}

bool FreeCellGame::isValidDescendingAltColor(const QVector<int> &col, int startIdx) const
{
    if (startIdx < 0 || startIdx >= col.size()) {
        return false;
    }
    for (int i = startIdx; i + 1 < col.size(); ++i) {
        int upper = col[i];
        int lower = col[i + 1];
        if (cardRank(upper) != cardRank(lower) + 1) {
            return false;
        }
        if (cardIsRed(upper) == cardIsRed(lower)) {
            return false;
        }
    }
    return true;
}

int FreeCellGame::emptyFreeCellCount() const
{
    int count = 0;
    for (int i = 0; i < 4; ++i) {
        if (m_freeCells[i] < 0) {
            ++count;
        }
    }
    return count;
}

int FreeCellGame::emptyTableauCount(int excludeCol) const
{
    int count = 0;
    for (int c = 0; c < 8; ++c) {
        if (c != excludeCol && m_tableaus[c].isEmpty()) {
            ++count;
        }
    }
    return count;
}

int FreeCellGame::maxMovableCards(bool toEmptyTableau) const
{
    int freeCells = emptyFreeCellCount();
    int emptyCols = emptyTableauCount(-1);
    if (toEmptyTableau && emptyCols > 0) {
        --emptyCols;
    }
    // Cap shift to avoid overflow (max 8 columns anyway)
    int mult = 1 << std::min(emptyCols, 8);
    return (freeCells + 1) * mult;
}

bool FreeCellGame::isMovableStack(int col, int startCardIndex) const
{
    if (col < 0 || col >= 8) {
        return false;
    }
    const QVector<int> &column = m_tableaus[col];
    if (startCardIndex < 0 || startCardIndex >= column.size()) {
        return false;
    }
    if (!isValidDescendingAltColor(column, startCardIndex)) {
        return false;
    }
    int count = column.size() - startCardIndex;
    return count <= maxMovableCards(false);
}

int FreeCellGame::foundationCount() const
{
    int total = 0;
    for (int i = 0; i < 4; ++i) {
        total += m_foundations[i].size();
    }
    return total;
}

bool FreeCellGame::canMove(int srcZone, int srcIndex, int srcCardIndex,
                           int dstZone, int dstIndex) const
{
    if (m_won) {
        return false;
    }
    if (srcZone == dstZone && srcIndex == dstIndex) {
        return false;
    }

    int movingCard = -1;
    int count = 1;

    if (srcZone == ZoneFreeCell) {
        if (srcIndex < 0 || srcIndex >= 4 || m_freeCells[srcIndex] < 0) {
            return false;
        }
        movingCard = m_freeCells[srcIndex];
        count = 1;
    } else if (srcZone == ZoneTableau) {
        if (srcIndex < 0 || srcIndex >= 8) {
            return false;
        }
        const QVector<int> &col = m_tableaus[srcIndex];
        if (srcCardIndex < 0 || srcCardIndex >= col.size()) {
            return false;
        }
        if (!isValidDescendingAltColor(col, srcCardIndex)) {
            return false;
        }
        movingCard = col[srcCardIndex];
        count = col.size() - srcCardIndex;
    } else {
        // Cannot move out of foundation in standard FreeCell
        return false;
    }

    if (dstZone == ZoneFreeCell) {
        if (dstIndex < 0 || dstIndex >= 4) {
            return false;
        }
        return count == 1 && m_freeCells[dstIndex] < 0;
    }

    if (dstZone == ZoneFoundation) {
        if (dstIndex < 0 || dstIndex >= 4 || count != 1) {
            return false;
        }
        const QVector<int> &fnd = m_foundations[dstIndex];
        if (fnd.isEmpty()) {
            return cardRank(movingCard) == 1; // Ace
        }
        int top = fnd.last();
        return cardSuit(movingCard) == cardSuit(top)
               && cardRank(movingCard) == cardRank(top) + 1;
    }

    if (dstZone == ZoneTableau) {
        if (dstIndex < 0 || dstIndex >= 8) {
            return false;
        }
        const QVector<int> &dstCol = m_tableaus[dstIndex];
        bool dstEmpty = dstCol.isEmpty();
        int freeCells = emptyFreeCellCount();
        int emptyCols = emptyTableauCount(dstEmpty ? dstIndex : -1);
        int limit = (freeCells + 1) * (1 << std::min(emptyCols, 8));
        if (count > limit) {
            return false;
        }
        if (dstEmpty) {
            return true;
        }
        int dstTop = dstCol.last();
        return cardIsRed(movingCard) != cardIsRed(dstTop)
               && cardRank(movingCard) + 1 == cardRank(dstTop);
    }

    return false;
}

bool FreeCellGame::performSingleMove(int srcZone, int srcIndex, int srcCardIndex,
                                     int dstZone, int dstIndex, int groupId)
{
    if (!canMove(srcZone, srcIndex, srcCardIndex, dstZone, dstIndex)) {
        return false;
    }

    QVector<int> cards;
    if (srcZone == ZoneFreeCell) {
        cards.append(m_freeCells[srcIndex]);
        m_freeCells[srcIndex] = -1;
    } else if (srcZone == ZoneTableau) {
        QVector<int> &col = m_tableaus[srcIndex];
        int count = col.size() - srcCardIndex;
        cards.reserve(count);
        for (int i = srcCardIndex; i < col.size(); ++i) {
            cards.append(col[i]);
        }
        col.resize(srcCardIndex);
    }

    if (dstZone == ZoneFreeCell) {
        m_freeCells[dstIndex] = cards.first();
    } else if (dstZone == ZoneFoundation) {
        m_foundations[dstIndex].append(cards.first());
    } else if (dstZone == ZoneTableau) {
        for (int card : cards) {
            m_tableaus[dstIndex].append(card);
        }
    }

    MoveRecord rec;
    rec.groupId = groupId;
    rec.srcZone = srcZone;
    rec.srcIndex = srcIndex;
    rec.dstZone = dstZone;
    rec.dstIndex = dstIndex;
    rec.count = cards.size();
    m_undoStack.append(rec);
    return true;
}

bool FreeCellGame::isSafeToAutoFoundation(int cardId) const
{
    int rank = cardRank(cardId);
    if (rank <= 2) {
        return true;
    }
    bool red = cardIsRed(cardId);

    // Find the lowest foundation rank among the two opposite-color suits.
    // Suit 0=C (black), 1=D (red), 2=H (red), 3=S (black).
    int oppSuit1 = red ? 0 : 1;
    int oppSuit2 = red ? 3 : 2;
    int rank1 = 0;
    int rank2 = 0;

    for (int f = 0; f < 4; ++f) {
        if (!m_foundations[f].isEmpty()) {
            int top = m_foundations[f].last();
            int s = cardSuit(top);
            if (s == oppSuit1) {
                rank1 = cardRank(top);
            } else if (s == oppSuit2) {
                rank2 = cardRank(top);
            }
        }
    }
    return std::min(rank1, rank2) >= rank - 1;
}

void FreeCellGame::runAutoFoundationMoves(int groupId)
{
    if (!m_autoMoveEnabled) {
        return;
    }

    bool moved = true;
    while (moved) {
        moved = false;

        // Check free cells
        for (int fc = 0; fc < 4 && !moved; ++fc) {
            int card = m_freeCells[fc];
            if (card >= 0 && isSafeToAutoFoundation(card)) {
                for (int f = 0; f < 4; ++f) {
                    if (canMove(ZoneFreeCell, fc, 0, ZoneFoundation, f)) {
                        performSingleMove(ZoneFreeCell, fc, 0, ZoneFoundation, f, groupId);
                        moved = true;
                        break;
                    }
                }
            }
        }

        // Check tableau top cards
        for (int c = 0; c < 8 && !moved; ++c) {
            if (m_tableaus[c].isEmpty()) {
                continue;
            }
            int idx = m_tableaus[c].size() - 1;
            int card = m_tableaus[c][idx];
            if (isSafeToAutoFoundation(card)) {
                for (int f = 0; f < 4; ++f) {
                    if (canMove(ZoneTableau, c, idx, ZoneFoundation, f)) {
                        performSingleMove(ZoneTableau, c, idx, ZoneFoundation, f, groupId);
                        moved = true;
                        break;
                    }
                }
            }
        }
    }
}

void FreeCellGame::ensureGameStarted()
{
    if (!m_gameStarted) {
        m_gameStarted = true;
        ++m_gamesPlayed;
        saveSettings();
        emit statsChanged();
    }
    if (!m_paused && !m_won && !m_timer.isActive()) {
        m_timer.start();
    }
}

void FreeCellGame::checkWinCondition()
{
    if (foundationCount() == 52 && !m_won) {
        m_won = true;
        m_timer.stop();
        ++m_gamesWon;
        ++m_currentStreak;
        if (m_currentStreak > m_bestStreak) {
            m_bestStreak = m_currentStreak;
        }
        if (m_bestTimeSeconds == 0 || (m_elapsedSeconds > 0 && m_elapsedSeconds < m_bestTimeSeconds)) {
            m_bestTimeSeconds = m_elapsedSeconds;
        }
        saveSettings();
        emit statsChanged();
        emit gameWon();
    }
}

bool FreeCellGame::moveCards(int srcZone, int srcIndex, int srcCardIndex,
                             int dstZone, int dstIndex)
{
    int groupId = m_nextGroupId;
    if (!performSingleMove(srcZone, srcIndex, srcCardIndex, dstZone, dstIndex, groupId)) {
        return false;
    }

    ++m_nextGroupId;
    ++m_moveCount;
    clearHint();
    ensureGameStarted();
    runAutoFoundationMoves(groupId);
    checkWinCondition();

    ++m_boardRevision;
    emit boardChanged();
    emit gameStateChanged();
    return true;
}

bool FreeCellGame::smartMove(int srcZone, int srcIndex, int srcCardIndex)
{
    if (m_won) {
        return false;
    }

    // 1. Try Foundation first (single card only)
    for (int f = 0; f < 4; ++f) {
        if (canMove(srcZone, srcIndex, srcCardIndex, ZoneFoundation, f)) {
            return moveCards(srcZone, srcIndex, srcCardIndex, ZoneFoundation, f);
        }
    }

    // 2. Try non-empty Tableau column
    for (int c = 0; c < 8; ++c) {
        if (!m_tableaus[c].isEmpty()
            && canMove(srcZone, srcIndex, srcCardIndex, ZoneTableau, c)) {
            return moveCards(srcZone, srcIndex, srcCardIndex, ZoneTableau, c);
        }
    }

    // 3. Try empty Tableau column (avoid pointlessly moving an entire single-stack column to another empty column)
    for (int c = 0; c < 8; ++c) {
        if (m_tableaus[c].isEmpty()) {
            if (srcZone == ZoneTableau && srcCardIndex == 0) {
                continue;
            }
            if (canMove(srcZone, srcIndex, srcCardIndex, ZoneTableau, c)) {
                return moveCards(srcZone, srcIndex, srcCardIndex, ZoneTableau, c);
            }
        }
    }

    // 4. Try empty FreeCell
    if (srcZone != ZoneFreeCell) {
        for (int fc = 0; fc < 4; ++fc) {
            if (canMove(srcZone, srcIndex, srcCardIndex, ZoneFreeCell, fc)) {
                return moveCards(srcZone, srcIndex, srcCardIndex, ZoneFreeCell, fc);
            }
        }
    }

    return false;
}

bool FreeCellGame::undo()
{
    if (m_undoStack.isEmpty() || m_won) {
        return false;
    }

    int targetGroup = m_undoStack.last().groupId;
    while (!m_undoStack.isEmpty() && m_undoStack.last().groupId == targetGroup) {
        MoveRecord rec = m_undoStack.takeLast();
        QVector<int> cards;
        cards.reserve(rec.count);

        if (rec.dstZone == ZoneFreeCell) {
            cards.append(m_freeCells[rec.dstIndex]);
            m_freeCells[rec.dstIndex] = -1;
        } else if (rec.dstZone == ZoneFoundation) {
            cards.append(m_foundations[rec.dstIndex].takeLast());
        } else if (rec.dstZone == ZoneTableau) {
            QVector<int> &dstCol = m_tableaus[rec.dstIndex];
            int start = dstCol.size() - rec.count;
            for (int i = start; i < dstCol.size(); ++i) {
                cards.append(dstCol[i]);
            }
            dstCol.resize(start);
        }

        if (rec.srcZone == ZoneFreeCell) {
            m_freeCells[rec.srcIndex] = cards.first();
        } else if (rec.srcZone == ZoneTableau) {
            for (int card : cards) {
                m_tableaus[rec.srcIndex].append(card);
            }
        }
    }

    if (m_moveCount > 0) {
        --m_moveCount;
    }
    clearHint();
    ++m_boardRevision;
    emit boardChanged();
    emit gameStateChanged();
    return true;
}

bool FreeCellGame::requestHint()
{
    clearHint();
    if (m_won) {
        return false;
    }

    auto setHint = [this](int sz, int si, int sc, int dz, int di) {
        m_hintSourceZone = sz;
        m_hintSourceIndex = si;
        m_hintSourceCardIndex = sc;
        m_hintDestZone = dz;
        m_hintDestIndex = di;
        emit hintChanged();
        return true;
    };

    // Priority 1: Any card to Foundation
    for (int fc = 0; fc < 4; ++fc) {
        for (int f = 0; f < 4; ++f) {
            if (canMove(ZoneFreeCell, fc, 0, ZoneFoundation, f)) {
                return setHint(ZoneFreeCell, fc, 0, ZoneFoundation, f);
            }
        }
    }
    for (int c = 0; c < 8; ++c) {
        if (!m_tableaus[c].isEmpty()) {
            int idx = m_tableaus[c].size() - 1;
            for (int f = 0; f < 4; ++f) {
                if (canMove(ZoneTableau, c, idx, ZoneFoundation, f)) {
                    return setHint(ZoneTableau, c, idx, ZoneFoundation, f);
                }
            }
        }
    }

    // Priority 2: FreeCell to non-empty Tableau
    for (int fc = 0; fc < 4; ++fc) {
        for (int c = 0; c < 8; ++c) {
            if (!m_tableaus[c].isEmpty() && canMove(ZoneFreeCell, fc, 0, ZoneTableau, c)) {
                return setHint(ZoneFreeCell, fc, 0, ZoneTableau, c);
            }
        }
    }

    // Priority 3: Tableau stack to non-empty Tableau (only if it breaks a non-matching parent or clears a column)
    for (int c = 0; c < 8; ++c) {
        const QVector<int> &col = m_tableaus[c];
        for (int r = 0; r < col.size(); ++r) {
            if (!isMovableStack(c, r)) {
                continue;
            }
            // Skip splitting an already-ordered sequence unless moving the top of the sequence
            if (r > 0 && cardRank(col[r - 1]) == cardRank(col[r]) + 1
                && cardIsRed(col[r - 1]) != cardIsRed(col[r])) {
                continue;
            }
            for (int dst = 0; dst < 8; ++dst) {
                if (dst != c && !m_tableaus[dst].isEmpty()
                    && canMove(ZoneTableau, c, r, ZoneTableau, dst)) {
                    return setHint(ZoneTableau, c, r, ZoneTableau, dst);
                }
            }
        }
    }

    // Priority 4: Move to empty Tableau (from FreeCell or partial Tableau column)
    for (int dst = 0; dst < 8; ++dst) {
        if (!m_tableaus[dst].isEmpty()) {
            continue;
        }
        for (int fc = 0; fc < 4; ++fc) {
            if (canMove(ZoneFreeCell, fc, 0, ZoneTableau, dst)) {
                return setHint(ZoneFreeCell, fc, 0, ZoneTableau, dst);
            }
        }
        for (int c = 0; c < 8; ++c) {
            const QVector<int> &col = m_tableaus[c];
            for (int r = 1; r < col.size(); ++r) {
                if (canMove(ZoneTableau, c, r, ZoneTableau, dst)) {
                    return setHint(ZoneTableau, c, r, ZoneTableau, dst);
                }
            }
        }
    }

    // Priority 5: Move top Tableau card to an empty FreeCell
    for (int c = 0; c < 8; ++c) {
        if (m_tableaus[c].size() > 1) {
            int idx = m_tableaus[c].size() - 1;
            for (int fc = 0; fc < 4; ++fc) {
                if (canMove(ZoneTableau, c, idx, ZoneFreeCell, fc)) {
                    return setHint(ZoneTableau, c, idx, ZoneFreeCell, fc);
                }
            }
        }
    }

    return false;
}

void FreeCellGame::clearHint()
{
    if (m_hintSourceZone != -1 || m_hintDestZone != -1) {
        m_hintSourceZone = -1;
        m_hintSourceIndex = -1;
        m_hintSourceCardIndex = -1;
        m_hintDestZone = -1;
        m_hintDestIndex = -1;
        emit hintChanged();
    }
}

void FreeCellGame::resetStats()
{
    m_gamesPlayed = 0;
    m_gamesWon = 0;
    m_currentStreak = 0;
    m_bestStreak = 0;
    m_bestTimeSeconds = 0;
    saveSettings();
    emit statsChanged();
}

void FreeCellGame::setPaused(bool paused)
{
    m_paused = paused;
    if (m_paused) {
        m_timer.stop();
    } else if (m_gameStarted && !m_won && !m_timer.isActive()) {
        m_timer.start();
    }
}

void FreeCellGame::onTimerTick()
{
    ++m_elapsedSeconds;
    emit timerChanged();
}

void FreeCellGame::loadSettings()
{
    QSettings settings;
    m_autoMoveEnabled = settings.value(QStringLiteral("autoMoveEnabled"), true).toBool();
    m_gamesPlayed = settings.value(QStringLiteral("gamesPlayed"), 0).toInt();
    m_gamesWon = settings.value(QStringLiteral("gamesWon"), 0).toInt();
    m_currentStreak = settings.value(QStringLiteral("currentStreak"), 0).toInt();
    m_bestStreak = settings.value(QStringLiteral("bestStreak"), 0).toInt();
    m_bestTimeSeconds = settings.value(QStringLiteral("bestTimeSeconds"), 0).toInt();
}

void FreeCellGame::saveSettings()
{
    QSettings settings;
    settings.setValue(QStringLiteral("autoMoveEnabled"), m_autoMoveEnabled);
    settings.setValue(QStringLiteral("gamesPlayed"), m_gamesPlayed);
    settings.setValue(QStringLiteral("gamesWon"), m_gamesWon);
    settings.setValue(QStringLiteral("currentStreak"), m_currentStreak);
    settings.setValue(QStringLiteral("bestStreak"), m_bestStreak);
    settings.setValue(QStringLiteral("bestTimeSeconds"), m_bestTimeSeconds);
}
