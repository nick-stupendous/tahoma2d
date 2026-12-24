#include "MobileStudioBridge.h"
#include "SheetItem.h"

#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlEngine>
#include <QStandardPaths>

int main(int argc, char *argv[]) {
  qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");
  QGuiApplication app(argc, argv);

  const QString stuffDir =
      QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/tahomastuff");
  QDir().mkpath(stuffDir);

  qmlRegisterType<SheetItem>("TahomaMobile", 1, 0, "SheetItem");

  MobileStudioBridge bridge;
  QQmlApplicationEngine engine;
  engine.rootContext()->setContextProperty(QStringLiteral("studio"), &bridge);
  engine.loadFromModule(QStringLiteral("TahomaMobile"), QStringLiteral("Main"));

  if (engine.rootObjects().isEmpty())
    return -1;
  return app.exec();
}
