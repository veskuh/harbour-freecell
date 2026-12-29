TARGET = harbour-freecell

CONFIG += sailfishapp c++11

HEADERS += \
    src/freecellgame.h

SOURCES += \
    src/main.cpp \
    src/freecellgame.cpp

DISTFILES += \
    qml/harbour-freecell.qml \
    qml/components/PlayingCard.qml \
    qml/pages/GamePage.qml \
    qml/pages/SelectDealDialog.qml \
    qml/pages/StatsPage.qml \
    qml/cover/CoverPage.qml \
    rpm/harbour-freecell.spec \
    harbour-freecell.desktop
