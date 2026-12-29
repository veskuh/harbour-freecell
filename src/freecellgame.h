#ifndef FREECELLGAME_H
#define FREECELLGAME_H

#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>

class FreeCellGame : public QObject
{
    Q_OBJECT

    Q_PROPERTY(int dealNumber READ dealNumber NOTIFY gameStateChanged)
    Q_PROPERTY(int moveCount READ moveCount NOTIFY gameStateChanged)
    Q_PROPERTY(int elapsedSeconds READ elapsedSeconds NOTIFY timerChanged)
    Q_PROPERTY(QString formattedTime READ formattedTime NOTIFY timerChanged)
    Q_PROPERTY(bool won READ won NOTIFY gameStateChanged)
    Q_PROPERTY(bool canUndo READ canUndo NOTIFY gameStateChanged)
    Q_PROPERTY(bool autoMoveEnabled READ autoMoveEnabled WRITE setAutoMoveEnabled NOTIFY settingsChanged)
    Q_PROPERTY(int boardRevision READ boardRevision NOTIFY boardChanged)

    Q_PROPERTY(QVariantList freeCells READ freeCells NOTIFY boardChanged)
    Q_PROPERTY(QVariantList foundations READ foundations NOTIFY boardChanged)
    Q_PROPERTY(QVariantList tableaus READ tableaus NOTIFY boardChanged)

    // Statistics
    Q_PROPERTY(int gamesPlayed READ gamesPlayed NOTIFY statsChanged)
    Q_PROPERTY(int gamesWon READ gamesWon NOTIFY statsChanged)
    Q_PROPERTY(int currentStreak READ currentStreak NOTIFY statsChanged)
    Q_PROPERTY(int bestStreak READ bestStreak NOTIFY statsChanged)
    Q_PROPERTY(int bestTimeSeconds READ bestTimeSeconds NOTIFY statsChanged)

    // Active hint highlight (-1 when inactive)
    Q_PROPERTY(int hintSourceZone READ hintSourceZone NOTIFY hintChanged)
    Q_PROPERTY(int hintSourceIndex READ hintSourceIndex NOTIFY hintChanged)
    Q_PROPERTY(int hintSourceCardIndex READ hintSourceCardIndex NOTIFY hintChanged)
    Q_PROPERTY(int hintDestZone READ hintDestZone NOTIFY hintChanged)
    Q_PROPERTY(int hintDestIndex READ hintDestIndex NOTIFY hintChanged)

public:
    enum Zone {
        ZoneFreeCell = 0,
        ZoneFoundation = 1,
        ZoneTableau = 2
    };
    Q_ENUM(Zone)

    explicit FreeCellGame(QObject *parent = nullptr);

    int dealNumber() const { return m_dealNumber; }
    int moveCount() const { return m_moveCount; }
    int elapsedSeconds() const { return m_elapsedSeconds; }
    QString formattedTime() const;
    bool won() const { return m_won; }
    bool canUndo() const { return !m_undoStack.isEmpty(); }
    bool autoMoveEnabled() const { return m_autoMoveEnabled; }
    int boardRevision() const { return m_boardRevision; }

    QVariantList freeCells() const;
    QVariantList foundations() const;
    QVariantList tableaus() const;

    int gamesPlayed() const { return m_gamesPlayed; }
    int gamesWon() const { return m_gamesWon; }
    int currentStreak() const { return m_currentStreak; }
    int bestStreak() const { return m_bestStreak; }
    int bestTimeSeconds() const { return m_bestTimeSeconds; }

    int hintSourceZone() const { return m_hintSourceZone; }
    int hintSourceIndex() const { return m_hintSourceIndex; }
    int hintSourceCardIndex() const { return m_hintSourceCardIndex; }
    int hintDestZone() const { return m_hintDestZone; }
    int hintDestIndex() const { return m_hintDestIndex; }

    void setAutoMoveEnabled(bool enabled);

    Q_INVOKABLE void newRandomDeal();
    Q_INVOKABLE void startDeal(int dealNum);
    Q_INVOKABLE void restartDeal();
    Q_INVOKABLE bool canMove(int srcZone, int srcIndex, int srcCardIndex,
                             int dstZone, int dstIndex) const;
    Q_INVOKABLE bool moveCards(int srcZone, int srcIndex, int srcCardIndex,
                               int dstZone, int dstIndex);
    Q_INVOKABLE bool smartMove(int srcZone, int srcIndex, int srcCardIndex);
    Q_INVOKABLE bool undo();
    Q_INVOKABLE bool requestHint();
    Q_INVOKABLE void clearHint();
    Q_INVOKABLE void resetStats();
    Q_INVOKABLE void setPaused(bool paused);

    Q_INVOKABLE int maxMovableCards(bool toEmptyTableau) const;
    Q_INVOKABLE bool isMovableStack(int col, int startCardIndex) const;
    Q_INVOKABLE int foundationCount() const;

    // Pure helpers (also handy for QML / tests)
    static int cardRank(int cardId) { return (cardId / 4) + 1; } // 1=A .. 13=K
    static int cardSuit(int cardId) { return cardId % 4; }       // 0=C, 1=D, 2=H, 3=S
    static bool cardIsRed(int cardId) { int s = cardSuit(cardId); return s == 1 || s == 2; }
    static QString rankLabel(int rank);
    static QString suitSymbol(int suit);

signals:
    void boardChanged();
    void gameStateChanged();
    void timerChanged();
    void settingsChanged();
    void statsChanged();
    void hintChanged();
    void gameWon();

private slots:
    void onTimerTick();

private:
    struct MoveRecord {
        int groupId;
        int srcZone;
        int srcIndex;
        int dstZone;
        int dstIndex;
        int count;
    };

    QVariantMap cardToVariantMap(int cardId, bool movable) const;
    bool isValidDescendingAltColor(const QVector<int> &col, int startIdx) const;
    int emptyFreeCellCount() const;
    int emptyTableauCount(int excludeCol = -1) const;
    bool isSafeToAutoFoundation(int cardId) const;
    bool performSingleMove(int srcZone, int srcIndex, int srcCardIndex,
                           int dstZone, int dstIndex, int groupId);
    void runAutoFoundationMoves(int groupId);
    void checkWinCondition();
    void ensureGameStarted();
    void loadSettings();
    void saveSettings();

    int m_freeCells[4];
    QVector<int> m_foundations[4];
    QVector<int> m_tableaus[8];
    QVector<MoveRecord> m_undoStack;

    int m_dealNumber = 1;
    int m_moveCount = 0;
    int m_elapsedSeconds = 0;
    int m_nextGroupId = 1;
    int m_boardRevision = 0;
    bool m_won = false;
    bool m_gameStarted = false;
    bool m_paused = false;
    bool m_autoMoveEnabled = true;

    int m_gamesPlayed = 0;
    int m_gamesWon = 0;
    int m_currentStreak = 0;
    int m_bestStreak = 0;
    int m_bestTimeSeconds = 0;

    int m_hintSourceZone = -1;
    int m_hintSourceIndex = -1;
    int m_hintSourceCardIndex = -1;
    int m_hintDestZone = -1;
    int m_hintDestIndex = -1;

    QTimer m_timer;
};

#endif // FREECELLGAME_H
