#include "NodeParser.h"
#include "syntax/BlockSyntax.h"
#include "syntax/InlineSyntax.h"
#include <QUuid>
#include <QSet>
#include <algorithm>

namespace {
struct Rule {
    QString type, marker, closing, kind;
    int level, priority;
    QVariantMap attributes;
};

QVector<Rule> compile(const QVariantList &definitions)
{
    QVector<Rule> rules;
    const QStringList kinds{"section","line","separator","inline","container","reference"};
    for (const auto &value : definitions) {
        const auto m = value.toMap();
        const auto name = m.value("name").toString();
        const auto marker = m.value("marker").toString();
        auto kind = m.value("kind","section").toString().toLower();
        if (kind.endsWith("rule")) kind.chop(4);
        const auto closing = m.value("closing",marker).toString();
        if (name.isEmpty() || marker.isEmpty() || closing.isEmpty() || !kinds.contains(kind)
            || !m.value("enabled",true).toBool()) continue;
        rules.append({name,marker,closing,kind,qMax(1,m.value("level").toInt()),
                      m.value("priority").toInt(),m.value("attributes").toMap()});
    }
    std::stable_sort(rules.begin(),rules.end(),[](const auto &a,const auto &b) {
        return a.priority == b.priority ? a.marker.size() > b.marker.size() : a.priority > b.priority;
    });
    return rules;
}

bool escaped(const QString &s, int pos)
{
    int n = 0;
    while (pos > 0 && s[--pos] == '\\') ++n;
    return n%2;
}
}

QVariantList parseNodes(const QString &s, const QVariantList &definitions, QVariantMap &stableIds)
{
    const auto rules = compile(definitions);
    const bool inlineRules = std::any_of(rules.begin(),rules.end(),[](const Rule &r) {
        return r.kind == "inline" || r.kind == "reference";
    });
    QVector<QVariantMap> nodes;
    QHash<QString,int> ordinals;
    QVariantMap ids;
    QSet<QString> used;
    struct Open { int index; QString closing; };
    QVector<Open> stack;
    auto add = [&](const QString &type, const QString &kind, int level, int start, int headerEnd,
                   int contentStart, int contentEnd, int end, const QString &title,
                   const QVariantMap &attributes = QVariantMap{}) {
        const QString key = type + ":" + kind + ":" + QString::number(start);
        QString id = stableIds.value(key).toString();
        if (id.isEmpty() || used.contains(id)) id = QUuid::createUuid().toString(QUuid::WithoutBraces);
        ids.insert(key,id);
        used.insert(id);
        nodes.append(QVariantMap{{"id",id},{"type",type},{"kind",kind},{"level",level},
            {"ordinal",++ordinals[type]},{"title",title},{"start",start},{"end",end},
            {"headerStart",start},{"headerEnd",headerEnd},{"contentStart",contentStart},
            {"contentEnd",contentEnd},{"parentId",QString()},{"attributes",attributes},
            {"children",QStringList{}}});
        return int(nodes.size()-1);
    };
    auto finish = [&](int contentEnd,int end) {
        auto &n = nodes[stack.takeLast().index];
        n["contentEnd"] = contentEnd;
        n["end"] = end;
    };
    QString fence;
    int code = -1;
    for (int start=0; start<s.size();) {
        const int lf = s.indexOf('\n',start);
        const int next = lf < 0 ? int(s.size()) : lf+1;
        int end = lf < 0 ? next : lf;
        if (end>start && s[end-1]=='\r') --end;
        const auto line = QStringView(s).mid(start,end-start);
        const int from = start;
        start = next;
        const bool inFence = !fence.isEmpty();
        if (BlockSyntax::fenceLine(line,fence)) {
            if (!inFence) {
                code = add("code","code",0,from,end,next,s.size(),s.size(),
                           line.trimmed().mid(fence.size()).trimmed().toString());
            } else {
                nodes[code]["contentEnd"] = from;
                nodes[code]["end"] = next;
            }
            continue;
        }
        if (inFence || line.trimmed().isEmpty()) continue;
        int container = stack.size()-1;
        while (container >= 0 && stack[container].closing.isEmpty()) --container;
        if (container >= 0 && line.trimmed() == stack[container].closing) {
            while (stack.size()-1 > container) finish(from,from);
            finish(from,next);
            continue;
        }
        const Rule *matched = nullptr;
        for (const auto &r : rules) {
            if (r.kind == "inline" || r.kind == "reference") continue;
            if (line.startsWith(r.marker) && (line.size()==r.marker.size() || line[r.marker.size()].isSpace())) {
                matched = &r;
                break;
            }
        }
        int body = from;
        if (matched) {
            const auto &r = *matched;
            body += r.marker.size();
            while (body<end && s[body].isSpace()) ++body;
            const auto title = s.mid(body,end-body).trimmed();
            if (r.kind == "section" || r.kind == "container") {
                if (r.kind == "section")
                    while (!stack.isEmpty() && stack.last().closing.isEmpty()
                           && nodes[stack.last().index]["level"].toInt() >= r.level) finish(from,from);
                const int i = add(r.type,r.kind,r.level,from,end,next,s.size(),s.size(),title,r.attributes);
                stack.append({i,r.kind == "container" ? r.closing : QString()});
            } else add(r.type,r.kind,r.level,from,body,body,end,end,title,r.attributes);
        } else {
            const auto p = BlockSyntax::prefix(line);
            body += p.text.size();
            const QString type = p.heading ? "heading" : p.list ? "listItem" :
                                 p.text.startsWith('>') ? "quote" : "paragraph";
            add(type,type,p.heading,from,body,body,end,end,p.heading ? s.mid(body,end-body) : QString());
        }
        if (!inlineRules) continue;
        const auto spans = parseInline(s,body,end);
        int span = 0;
        for (int pos=body; pos<end;) {
            while (span<spans.size() && spans[span].start<pos) ++span;
            if (span<spans.size() && spans[span].start==pos && spans[span].marker.startsWith('`')) {
                pos = spans[span].end;
                continue;
            }
            if (escaped(s,pos)) { ++pos; continue; }
            int advance = pos+1;
            for (const auto &r : rules) {
                if (r.kind != "inline" && r.kind != "reference") continue;
                if (!QStringView(s).mid(pos,end-pos).startsWith(r.marker)) continue;
                const int a = pos+r.marker.size();
                int b = a;
                int probe = span;
                while ((b = QStringView(s).left(end).indexOf(r.closing,b)) >= 0) {
                    while (probe < spans.size() && (spans[probe].end <= b
                           || !spans[probe].marker.startsWith('`'))) ++probe;
                    if (probe < spans.size() && spans[probe].start < b+r.closing.size())
                        b = spans[probe].end;
                    else if (escaped(s,b)) ++b;
                    else break;
                }
                if (b <= a) continue;
                advance = b+r.closing.size();
                auto attrs = r.attributes;
                const auto title = s.mid(a,b-a);
                if (r.kind == "reference") attrs["target"] = title;
                add(r.type,r.kind,r.level,pos,a,a,b,advance,title,attrs);
                break;
            }
            pos = advance;
        }
    }
    QVector<int> parents;
    QVector<QStringList> children(nodes.size());
    for (int i=0; i<nodes.size(); ++i) {
        auto &n = nodes[i];
        while (!parents.isEmpty() && (nodes[parents.last()]["end"].toInt() < n["end"].toInt()
               || nodes[parents.last()]["end"].toInt() <= n["start"].toInt())) parents.removeLast();
        if (!parents.isEmpty()) {
            n["parentId"] = nodes[parents.last()]["id"];
            children[parents.last()].append(n["id"].toString());
        }
        parents.append(i);
    }
    QVariantList result;
    for (int i=0; i<nodes.size(); ++i) {
        nodes[i]["children"] = children[i];
        result.append(nodes[i]);
    }
    stableIds = ids;
    return result;
}
