#pragma once
#include "MarkdownDocument.h"
#include <QImage>

class MarkdownEditController : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(MarkdownDocument *document MEMBER m_document REQUIRED)
    Q_PROPERTY(QString typingMarker READ typingMarker NOTIFY typingMarkerChanged)
public:
    using QObject::QObject;
    QString typingMarker() const { return m_marker; }
    Q_INVOKABLE void clearTyping() {
        if (m_marker.isEmpty()) return;
        m_marker.clear();
        emit typingMarkerChanged();
    }
    Q_INVOKABLE bool run(const QString &command, int left, int right, int cursor,
                         const QString &argument = {});
signals:
    void typingMarkerChanged();
    void imagePasteRequested(const QImage &image);
private:
    QString m_marker;
    MarkdownDocument *m_document = nullptr;
};
