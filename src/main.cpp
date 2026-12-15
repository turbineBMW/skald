// skald — a desktop player for your Audible library, built on Audible's own web player.

#include <QDir>
#include <QGuiApplication>
#include <QIcon>
#include <QNetworkAccessManager>
#include <QNetworkDiskCache>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlNetworkAccessManagerFactory>
#include <QQuickWindow>
#include <QQuickStyle>
#include <QQuickWebEngineProfile>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QUrl>
#include <QWebEngineCookieStore>
#include <QtWebEngineQuick>

#include "backend.h"
#include "mpris.h"
#include "theme.h"
#include "translator.h"

// Covers come from Amazon's image host; keeping them on disk means the
// library draws at once on the next start instead of fetching 200 images.
class CoverCache : public QQmlNetworkAccessManagerFactory {
public:
    QNetworkAccessManager *create(QObject *parent) override {
        auto *manager = new QNetworkAccessManager(parent);
        auto *cache = new QNetworkDiskCache(manager);
        cache->setCacheDirectory(QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation)
                                 + "/skald/cover-cache");
        cache->setMaximumCacheSize(200 * 1024 * 1024);
        manager->setCache(cache);
        return manager;
    }
};

int main(int argc, char *argv[]) {
    // Qt WebEngine looks for Widevine on its own only where an x86-64 Chrome
    // keeps it, so on ARM (and for a module only a browser profile has) it
    // plays nothing protected. Naming the module Skald found settles both.
    // Read when WebEngine starts, so it is set before initialize().
    const QString widevine = Backend::findWidevine();
    if (!widevine.isEmpty()) {
        QByteArray flags = qgetenv("QTWEBENGINE_CHROMIUM_FLAGS");
        if (!flags.contains("--widevine-path"))
            qputenv("QTWEBENGINE_CHROMIUM_FLAGS", (flags + " --widevine-path=" + widevine.toLocal8Bit()).trimmed());
    }

    // Has to run before the application object exists.
    QtWebEngineQuick::initialize();

    QGuiApplication app(argc, argv);
    app.setApplicationName("skald");
    app.setApplicationVersion("0.2.0");

    // Matches the window to skald.desktop, so the compositor (Wayland app_id)
    // and the launcher pick up the installed icon.
    app.setDesktopFileName("skald");
    app.setWindowIcon(QIcon::fromTheme("skald"));

    // The controls are drawn to libadwaita's measures in Skald's own QML;
    // Basic is only the plain base they are built on.
    QQuickStyle::setStyle("Basic");

    // A translucent chapter sidebar shows the desktop through the window.
    QQuickWindow::setDefaultAlphaBuffer(true);

    // Symbolic icons come from the desktop's icon theme, as in a GTK app, and
    // from Adwaita's (which GTK always falls back to) where it has none.
    QIcon::setFallbackThemeName("Adwaita");

    // Installed before anything is translated, and every qsTr() binding is
    // re-evaluated when the Omarchy language changes.
    Translator translator;
    app.installTranslator(&translator);

    Theme theme;
    Backend backend;
    Mpris mpris(&backend);

    // One browser profile for both pages, kept on disk so the Audible
    // sign-in survives a restart. It presents as the Chromium it is, without
    // the Qt token some sites treat as an unknown browser.
    QQuickWebEngineProfile profile("skald");
    profile.setPersistentCookiesPolicy(QQuickWebEngineProfile::ForcePersistentCookies);
    profile.setHttpUserAgent(profile.httpUserAgent().remove(QRegularExpression(" QtWebEngine/\\S+")));
    QObject::connect(&backend, &Backend::clearSession, &profile, [&profile] {
        profile.cookieStore()->deleteAllCookies();
        profile.clearHttpCache();
    });

    CoverCache covers;
    QQmlApplicationEngine engine;
    engine.setNetworkAccessManagerFactory(&covers);
    QObject::connect(&translator, &Translator::changed, &engine, &QQmlEngine::retranslate);
    engine.rootContext()->setContextProperty("translator", &translator);
    engine.rootContext()->setContextProperty("theme", &theme);
    engine.rootContext()->setContextProperty("backend", &backend);
    engine.rootContext()->setContextProperty("webProfile", &profile);
    engine.load(QUrl("qrc:/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return 1;

    return app.exec();
}
