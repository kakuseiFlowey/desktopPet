#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

class ShareService : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit ShareService(QObject *parent = nullptr);
    ~ShareService() override;

    Q_INVOKABLE void shareScore(int score);
    void reportCopyResult(bool succeeded);

signals:
    void copySucceeded();
    void copyFailed();
};
