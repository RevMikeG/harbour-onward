#include <sailfishapp.h>
#include <QGuiApplication>
#include <QQuickView>
#include <QQmlContext>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrlQuery>
#include <QJsonDocument>
#include <QTimer>
#include <memory>

class Transitous : public QObject {
    Q_OBJECT
    QNetworkAccessManager manager;
public:
    Q_INVOKABLE void request(const QString &kind, const QString &first, const QString &second = QString()) {
        QUrl url("https://api.transitous.org/api/" + QString(kind == "plan" ? "v5/plan" : kind == "departures" ? "v5/stoptimes" : "v1/geocode"));
        QUrlQuery query;
        if (kind == "plan") {
            query.addQueryItem("fromPlace", first);
            query.addQueryItem("toPlace", second);
        } else if (kind == "departures") {
            if (second == "nearby") {
                query.addQueryItem("center", first);
                query.addQueryItem("radius", "1000");
            } else query.addQueryItem("stopId", first);
            query.addQueryItem("n", "20");
        } else {
            query.addQueryItem("text", first);
            query.addQueryItem("type", "STOP");
        }
        url.setQuery(query);
        QNetworkRequest request(url);
        request.setRawHeader("User-Agent", "Onward/0.3.0 (https://github.com/RevMikeG/harbour-onward)");
        request.setRawHeader("Accept", "application/json");
        auto reply = manager.get(request);
        QTimer::singleShot(30000, reply, [reply]() { if (reply->isRunning()) reply->abort(); });
        connect(reply, &QNetworkReply::finished, this, [this, reply, kind]() {
            QString error;
            QVariant data;
            if (reply->error() != QNetworkReply::NoError) error = reply->errorString();
            else {
                QJsonParseError parseError;
                auto doc = QJsonDocument::fromJson(reply->readAll(), &parseError);
                if (parseError.error != QJsonParseError::NoError) error = parseError.errorString();
                else data = doc.toVariant();
            }
            emit completed(kind, data, error);
            reply->deleteLater();
        });
    }
signals:
    void completed(QString kind, QVariant data, QString error);
};

int main(int argc, char *argv[]) {
    std::unique_ptr<QGuiApplication> app(SailfishApp::application(argc, argv));
    Transitous transitous;
    std::unique_ptr<QQuickView> view(SailfishApp::createView());
    view->rootContext()->setContextProperty("transitous", &transitous);
    view->setSource(SailfishApp::pathTo("qml/harbour-onward.qml"));
    view->show();
    return app->exec();
}
#include "harbour-onward.moc"
