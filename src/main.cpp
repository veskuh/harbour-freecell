#include <QGuiApplication>
#include <QQmlContext>
#include <QQuickView>
#include <QScopedPointer>
#include <sailfishapp.h>

#include "freecellgame.h"

int main(int argc, char *argv[])
{
    QScopedPointer<QGuiApplication> app(SailfishApp::application(argc, argv));
    app->setOrganizationName(QStringLiteral("net.veskuh"));
    app->setApplicationName(QStringLiteral("harbour-freecell"));

    QScopedPointer<QQuickView> view(SailfishApp::createView());

    FreeCellGame game;
    view->rootContext()->setContextProperty(QStringLiteral("game"), &game);
    view->setSource(SailfishApp::pathTo(QStringLiteral("qml/harbour-freecell.qml")));
    view->show();

    return app->exec();
}
