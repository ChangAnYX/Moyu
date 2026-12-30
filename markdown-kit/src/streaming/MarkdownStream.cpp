#include "MarkdownStream.h"

#include <QUuid>
#include "syntax/BlockSyntax.h"
#include "parser/NodeParser.h"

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
    resetRegions();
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
    m_markdown += m_pending;
    m_pending.clear();
    m_stable=m_markdown.size();
    QVariantMap ids;
    m_nodes=parseNodes(m_markdown,m_rules,ids);
    setRunning(false);
    emit markdownChanged();
    emit streamFinished(token);
    return true;
}

bool MarkdownStream::cancel(const QString &token)
{
    if (!m_running || token.isEmpty() || token != m_token)
        return false;
    m_flushTimer.stop();
    m_pending.clear();
    m_markdown.clear();
    resetRegions();
    setRunning(false);
    emit markdownChanged();
    emit streamCancelled(token);
    return true;
}

void MarkdownStream::flushPending()
{
    if (m_pending.isEmpty())
        return;
    int take=m_pending.size();
    if (m_pending.back().isHighSurrogate() || m_pending.back()=='\r') --take;
    if (!take) return;
    m_markdown+=QStringView(m_pending).left(take);
    m_pending.remove(0,take);
    scan();
    emit markdownChanged();
}

void MarkdownStream::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    emit runningChanged();
}

void MarkdownStream::resetRegions()
{
    m_stable=m_line=m_probe=0;
    m_nodes.clear();
    m_fence.clear();
    m_containers.clear();
    emit regionsReset();
}

void MarkdownStream::setRules(const QVariantList &rules)
{
    if (rules==m_rules) return;
    m_rules=rules;
    resetRegions();
    if (m_running) scan();
    else {
        m_stable=m_markdown.size();
        QVariantMap ids;
        m_nodes=parseNodes(m_markdown,m_rules,ids);
    }
    emit rulesChanged();
    emit markdownChanged();
}

// A blank line ends an inline paragraph/table, but not a fence or container.
// Never parse the trailing unfinished line, even at a chunk boundary.
void MarkdownStream::scan()
{
    const int previous=m_stable;
    for (;;) {
        const int lf=m_markdown.indexOf('\n',m_probe);
        if (lf<0) break;
        const auto line=QStringView(m_markdown).mid(m_line,lf-m_line);
        m_probe=m_line=lf+1;
        if (BlockSyntax::fenceLine(line,m_fence) || !m_fence.isEmpty()) continue;
        if (!m_containers.isEmpty() && line.trimmed()==m_containers.last()) {
            m_containers.removeLast();
            continue;
        }
        if (line.trimmed().isEmpty()) {
            if (m_containers.isEmpty()) m_stable=m_line;
            continue;
        }
        for (const auto &v : std::as_const(m_rules)) {
            const auto rule=v.toMap();
            const QString marker=rule["marker"].toString();
            const QString kind=rule["kind"].toString().toLower();
            if ((kind=="container" || kind=="containerrule") && rule.value("enabled",true).toBool()
                && !marker.isEmpty() && line.startsWith(marker)
                && (line.size()==marker.size() || line[marker.size()].isSpace())) {
                m_containers.append(rule.value("closing",marker).toString());
                break;
            }
        }
    }
    m_probe=m_markdown.size();
    if (previous<m_stable) emit regionReady(m_markdown.mid(previous,m_stable-previous));
}
