#include "LogRuntime.h"

#include <QDebug>

void LogRuntime::debug(const QString &message) const { qDebug().noquote() << message; }

void LogRuntime::info(const QString &message) const { qInfo().noquote() << message; }

void LogRuntime::warning(const QString &message) const { qWarning().noquote() << message; }

void LogRuntime::error(const QString &message) const { qCritical().noquote() << message; }

