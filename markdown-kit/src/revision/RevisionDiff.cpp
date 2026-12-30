#include "RevisionDiff.h"
#include "MarkdownDocument.h"
#include "parser/NodeParser.h"
#include <QTextBoundaryFinder>
#include <QUuid>

namespace {
struct Unit {
    int pos;
    QStringView text;
    QString kind;
};
using Units = QVector<Unit>;

Units blocks(const QString &text, const QVariantList &rules)
{
    QVariantMap ids;
    QHash<int,QVariantMap> headers;
    for (const auto &v : parseNodes(text, rules, ids)) {
        const auto n = v.toMap();
        if (n["kind"] != "reference" && n["kind"] != "inline")
            headers.insert(n["start"].toInt(), n);
    }
    Units result;
    for (int p = 0; p < text.size();) {
        const auto n = headers.value(p);
        const auto kind = n["kind"].toString();
        int next = text.indexOf('\n',p) + 1;
        if (!next) next = text.size();
        if (kind == "code" || kind == "container") next = n["end"].toInt();
        result.append({p,QStringView(text).mid(p,next-p),kind});
        p = next;
    }
    return result;
}

Units graphemes(QStringView text)
{
    Units result;
    QTextBoundaryFinder finder(QTextBoundaryFinder::Grapheme,text);
    int start = 0;
    for (int p = finder.toNextBoundary(); p >= 0; p = finder.toNextBoundary()) {
        result.append({start,text.mid(start,p-start),{}});
        start = p;
    }
    return result;
}

// Equal units anchor the diff. Bound the matrix even for unrelated long chapters.
template<class EmitGap>
void gaps(const Units &a, const Units &b, EmitGap gap)
{
    int i = 0, n = a.size(), m = b.size();
    while (i < n && i < m && a[i].text == b[i].text) ++i;
    int j = i;
    while (n > i && m > j && a[n-1].text == b[m-1].text) { --n; --m; }
    if (i == n || j == m || qint64(n-i)*(m-j) > 500000) {
        if (i < n || j < m) gap(i,n,j,m);
        return;
    }
    const int x = i, y = j, stride = m-j+1;
    QVector<int> matrix((n-i+1)*stride);
    auto at = [&](int p,int q) -> int & { return matrix[(p-x)*stride+q-y]; };
    for (int p=n-1; p>=i; --p)
        for (int q=m-1; q>=j; --q)
            at(p,q) = a[p].text == b[q].text ? 1+at(p+1,q+1) : qMax(at(p+1,q),at(p,q+1));
    int left=i, right=j;
    while (i<n && j<m) {
        if (a[i].text == b[j].text) {
            if (left<i || right<j) gap(left,i,right,j);
            left=++i;
            right=++j;
        } else if (at(i+1,j) >= at(i,j+1)) ++i;
        else ++j;
    }
    if (left<n || right<m) gap(left,n,right,m);
}

int offset(const Units &u, int index)
{
    if (index < u.size()) return u[index].pos;
    return u.isEmpty() ? 0 : u.last().pos + u.last().text.size();
}

QVariantMap item(int start,const QString &before,const QString &after,const QString &kind)
{
    const QString action = before.isEmpty() ? "insert" : after.isEmpty() ? "delete" : "replace";
    return {{"id",QUuid::createUuid().toString(QUuid::WithoutBraces)},
            {"start",start},{"end",start+int(before.size())},{"before",before},{"after",after},
            {"kind",kind},{"action",action},{"inlineSpans",QVariantList{QVariantMap{
                {"beforeStart",0},{"beforeLength",int(before.size())},{"before",before},{"after",after}}}}};
}

// Only promote exact sibling rotations: moveNode also preserves anchors and stable IDs.
QVariantMap movement(const MarkdownDocument &doc,int start,int end,const QString &proposal)
{
    if (end-start != proposal.size() || doc.rules().isEmpty()) return {};
    const QString source = doc.markdown();
    const QString nl = source.contains("\r\n") ? "\r\n" : "\n";
    const bool pad = end == source.size() && !source.endsWith('\n');
    const QString wanted = pad ? proposal+nl : proposal;
    QHash<QString,QVector<QVariantMap>> groups;
    for (const auto &v : doc.nodes()) {
        const auto n = v.toMap();
        if (n["kind"] == "section" && n["start"].toInt() >= start && n["end"].toInt() <= end)
            groups[n["parentId"].toString()].append(n);
    }
    for (const auto &siblings : std::as_const(groups)) {
        int first=0, last=siblings.size()-1;
        auto same = [&](int i) {
            int p=siblings[i]["start"].toInt(), len=siblings[i]["end"].toInt()-p;
            return QStringView(source).mid(p,len) == QStringView(proposal).mid(p-start,len);
        };
        while (first<last && same(first)) ++first;
        while (last>first && same(last)) --last;
        if (first>=last) continue;
        for (bool earlier : {true,false}) {
            const auto &a = siblings[earlier ? last : first], &b = siblings[earlier ? first : last];
            if (a["level"] != b["level"]) continue;
            int from=a["start"].toInt()-start, to=a["end"].toInt()-start;
            int dest=b[earlier ? "start" : "end"].toInt()-start;
            QString check = source.mid(start,end-start);
            if (pad) {
                check += nl;
                if (to == proposal.size()) to += nl.size();
                if (dest == proposal.size()) dest += nl.size();
            }
            const auto chunk = check.mid(from,to-from);
            check.remove(from,to-from).insert(earlier ? dest : dest-chunk.size(),chunk);
            if (check != wanted) continue;
            auto change = item(a["start"].toInt(),source.mid(start+from,a["end"].toInt()-start-from),{}, "section");
            change["action"]="move";
            change["nodeId"]=a["id"];
            change["targetId"]=b["id"];
            change["earlier"]=earlier;
            change["title"]=a["title"];
            change["targetTitle"]=b["title"];
            return change;
        }
    }
    return {};
}
}

QVariantList revisionDiff(const MarkdownDocument &doc,int start,int end,const QString &proposal)
{
    const QString original = doc.markdown().mid(start,end-start);
    if (original == proposal) return {};
    const auto move = movement(doc,start,end,proposal);
    if (!move.isEmpty()) return {move};
    const Units a=blocks(original,doc.rules()), b=blocks(proposal,doc.rules());
    QVariantList result;
    gaps(a,b,[&](int i,int n,int j,int m) {
        while (i<n && j<m) {
            const Unit &old=a[i++], &next=b[j++];
            if (old.text == next.text) continue;
            QString kind = next.kind.isEmpty() ? old.kind : next.kind;
            const auto atomic = [](const QString &k) { return k=="section" || k=="code" || k=="container"; };
            if (atomic(old.kind) || atomic(next.kind) || old.kind != next.kind) {
                result.append(item(start+old.pos,old.text.toString(),next.text.toString(),atomic(old.kind) ? old.kind : kind));
                continue;
            }
            const auto left=graphemes(old.text), right=graphemes(next.text);
            QVariantList spans;
            bool format=false;
            gaps(left,right,[&](int l,int r,int u,int v) {
                QString removed=old.text.mid(offset(left,l),offset(left,r)-offset(left,l)).toString();
                QString added=next.text.mid(offset(right,u),offset(right,v)-offset(right,u)).toString();
                for (auto c : removed+added)
                    if (QStringLiteral("*_~`[]()").contains(c)) format=true;
                spans.append(item(start+old.pos+offset(left,l),removed,added,kind));
            });
            if (format && spans.size()>1)
                result.append(item(start+old.pos,old.text.toString(),next.text.toString(),kind));
            else result += spans;
        }
        if (i<n || j<m) {
            const int left=offset(a,i), right=offset(b,j);
            QString kind=i<n ? a[i].kind : b[j].kind;
            for (int p=i;p<n;++p) if (a[p].kind=="section") kind="section";
            for (int p=j;p<m;++p) if (b[p].kind=="section") kind="section";
            result.append(item(start+left,original.mid(left,offset(a,n)-left),
                               proposal.mid(right,offset(b,m)-right),kind));
        }
    });
    return result;
}
