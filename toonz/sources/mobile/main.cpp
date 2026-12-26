#include "MobileStudioBridge.h"
#include "SheetItem.h"

#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QStandardPaths>

class LevelStripProvider : public QQuickImageProvider {
public:
  explicit LevelStripProvider(MobileStudioBridge *bridge)
      : QQuickImageProvider(QQuickImageProvider::Image), m_bridge(bridge) {}

  QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override {
    const QString idxPart = id.section(QLatin1Char('?'), 0, 0);
    bool ok = false;
    const int idx = idxPart.toInt(&ok);
    QImage img = (ok && m_bridge) ? m_bridge->frameImageAt(idx) : QImage();
    if (img.isNull()) {
      img = QImage(96, 64, QImage::Format_ARGB32_Premultiplied);
      img.fill(QColor(QStringLiteral("#FFFFFF")));
    }
    if (requestedSize.isValid())
      img = img.scaled(requestedSize, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    if (size)
      *size = img.size();
    return img;
  }

private:
  MobileStudioBridge *m_bridge = nullptr;
};

int main(int argc, char *argv[]) {
  qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");
  QGuiApplication app(argc, argv);

  const QString stuffDir =
      QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/tahomastuff");
  QDir().mkpath(stuffDir);

  qmlRegisterType<SheetItem>("TahomaMobile", 1, 0, "SheetItem");

  MobileStudioBridge bridge;
  QQmlApplicationEngine engine;
  engine.addImageProvider(QStringLiteral("levelstrip"), new LevelStripProvider(&bridge));
  engine.rootContext()->setContextProperty(QStringLiteral("appStudio"), &bridge);
  engine.loadFromModule(QStringLiteral("TahomaMobile"), QStringLiteral("Main"));

  if (engine.rootObjects().isEmpty())
    return -1;
  return app.exec();
}
