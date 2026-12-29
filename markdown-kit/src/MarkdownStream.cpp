#include "MarkdownStream.h"

#include <QUuid>

MarkdownStream::MarkdownStream(QObject *parent)
    : QObject(parent)
{
    m_flushTimer.setParent(this);
    m_flushTimer.setInterval(33);
    m_flushTimer.setSingleShot(true);
    connect(&m_flushTimer, &QTimer::timeout, this, &MarkdownStream::flushPending);
}

QString MarkdownStream::begin()
{
    m_flushTimer.stop();
    m_pending.clear();
    m_markdown.clear();
    m_token = QUuid::createUuid().toString(QUuid::WithoutBraces);
    setRunning(true);
    emit markdownChanged();
    return m_token;
}

bool MarkdownStream::append(const QString &token, const QString &chunk)
{
    if (!m_running || token.isEmpty() || token != m_token)
        return false;
    if (chunk.isEmpty())
        return true;
    m_pending += chunk;
    if (!m_flushTimer.isActive())
        m_flushTimer.start();
    return true;
}

bool MarkdownStream::finish(const QString &token)
{
    if (!m_running || token.isEmpty() || token != m_token)
        return false;
    m_flushTimer.stop();
    flushPending();
    setRunning(false);
    emit streamFinished(token);
    return true;
}

bool MarkdownStream::cancel(const QString &token)
{
    if (!m_running || token.isEmpty() || token != m_token)
        return false;
    m_flushTimer.stop();
    m_pending.clear();
    setRunning(false);
    emit streamCancelled(token);
    return true;
}

void MarkdownStream::flushPending()
{
    if (m_pending.isEmpty())
        return;
    m_markdown += m_pending;
    m_pending.clear();
    emit markdownChanged();
}

void MarkdownStream::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    emit runningChanged();
}
