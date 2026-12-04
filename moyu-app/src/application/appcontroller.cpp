#include "appcontroller.h"
#include "controller/ProjectController.h"
#include "ui/diagnostics/perftrace.h"
#include <QDateTime>
#include <QCoreApplication>
#include <QDebug>
#include <QJsonDocument>
#include <QFutureWatcher>
#include <QQmlEngine>
#include <QUuid>
#include <QtConcurrent>
#include <algorithm>
#include <initializer_list>
#include <utility>

namespace {
QVariantMap record(std::initializer_list<std::pair<QString, QVariant>> values)
{
    QVariantMap result;
    for (const auto &value : values) result.insert(value.first, value.second);
    return result;
}

QVariantMap uiProject(QVariantMap row)
{
    row.insert("style", row.value("writing_style"));
    row.insert("rules", row.value("ai_rules"));
    row.insert("master", row.value("master_outline"));
    row.insert("archived", row.value("is_archive").toBool());
    return row;
}

QVariantMap uiVolume(QVariantMap row)
{
    row.insert("body", row.value("outline_text"));
    return row;
}

QVariantMap uiPersona(QVariantMap row)
{
    row.insert("title", row.value("name"));
    row.insert("subtitle", row.value("role"));
    row.insert("body", row.value("summary_text"));
    for (const auto &pair : {qMakePair("identity", "identity_text"),
                             qMakePair("tags", "tags_text"),
                             qMakePair("initialDisplayName", "initial_display_name"),
                             qMakePair("initialStage", "initial_stage"),
                             qMakePair("initialState", "initial_state"),
                             qMakePair("initialReaderKnowledge", "initial_reader_knowledge"),
                             qMakePair("initialDisguise", "initial_disguise")})
        row.insert(QLatin1String(pair.first), row.value(QLatin1String(pair.second)));
    row.insert("capabilityCatalog", QVariantList{});
    return row;
}

QVariantMap uiLore(QVariantMap row)
{
    row.insert("title", row.value("name"));
    row.insert("subtitle", row.value("category"));
    row.insert("body", row.value("description"));
    row.insert("initialState", row.value("initial_state"));
    row.insert("rule", row.value("rule_text"));
    row.insert("limits", row.value("limits_text"));
    row.insert("authorNotes", row.value("author_notes"));
    row.insert("connections", row.value("connections_text"));
    return row;
}

QVariantMap uiRelation(QVariantMap row)
{
    row.insert("from", row.value("from_id"));
    row.insert("to", row.value("to_id"));
    row.insert("fromType", row.value("from_kind"));
    row.insert("toType", row.value("to_kind"));
    row.insert("initialActive", row.value("initial_active").toBool());
    return row;
}

QVariantMap uiItem(QVariantMap row)
{
    row.insert("initialOwnerId", row.value("initial_owner_id"));
    row.insert("initialHeld", row.value("initial_held").toBool());
    return row;
}

QVariantMap uiVersion(QVariantMap row)
{
    row.insert("title", row.value("label"));
    row.insert("wordCount", row.value("word_count"));
    row.insert("createdAt", row.value("created_at_ms"));
    row.insert("subtitle", QDateTime::fromMSecsSinceEpoch(row.value("created_at_ms").toLongLong())
                               .toString(QStringLiteral("yyyy-MM-dd HH:mm")));
    return row;
}

QVariantMap uiEffect(const QVariantMap &row)
{
    QVariantMap effect = QJsonDocument::fromJson(row.value("payload_json").toByteArray())
                             .toVariant().toMap();
    effect.insert("type", row.value("effect_type"));
    effect.insert("target_id", row.value("target_id"));
    return effect;
}

QString effectTarget(const QVariantMap &effect)
{
    for (const QString &key : {QStringLiteral("target_id"), QStringLiteral("charId"),
                               QStringLiteral("loreId"), QStringLiteral("relationId"),
                               QStringLiteral("itemId"), QStringLiteral("capabilityId"),
                               QStringLiteral("subjectId")}) {
        const QString id = effect.value(key).toString();
        if (!id.isEmpty()) return id;
    }
    return {};
}

QVector<QVariantMap> dbEffects(const QVariantList &effects)
{
    QVector<QVariantMap> rows;
    for (const QVariant &value : effects) {
        const QVariantMap effect = value.toMap();
        rows.append({{"effect_type", effect.value("effect_type", effect.value("type"))},
                     {"target_id", effectTarget(effect)},
                     {"payload_json", QString::fromUtf8(QJsonDocument::fromVariant(effect)
                                                   .toJson(QJsonDocument::Compact))}});
    }
    return rows;
}

int countWords(const QString &body)
{
    int count = 0;
    for (const QChar character : body) {
        if (!character.isSpace()) ++count;
    }
    return count;
}

QVector<QVariantMap> buildOutlineRows(const QVector<QVariantMap> &chapters,
                                      const QVector<QVariantMap> &volumes,
                                      const QString &search,
                                      const QString &volumeFilter,
                                      const QSet<QString> &collapsedVolumes)
{
    QHash<QString, QVector<QVariantMap>> grouped;
    for (const QVariantMap &chapter : chapters) {
        const QString volumeId = chapter.value("volumeId").toString();
        const QString key = volumeId.isEmpty()
            ? QStringLiteral("title:") + chapter.value("volume").toString()
            : QStringLiteral("id:") + volumeId;
        grouped[key].append(chapter);
    }

    QVector<QVariantMap> rows;
    for (const QVariantMap &volume : volumes) {
        const QString volumeId = volume.value("id").toString();
        const QString volumeTitle = volume.value("title").toString();
        if (volumeFilter != QStringLiteral("所有卷") && volumeFilter != volumeTitle)
            continue;

        QVector<QVariantMap> visibleChapters;
        const bool volumeMatches = volumeTitle.contains(search, Qt::CaseInsensitive);
        QVector<QVariantMap> volumeChapters = grouped.value(QStringLiteral("id:") + volumeId);
        volumeChapters += grouped.value(QStringLiteral("title:") + volumeTitle);
        for (const QVariantMap &chapter : std::as_const(volumeChapters)) {
            const QString number = QString::number(chapter.value("number").toInt());
            if (!search.isEmpty() && !volumeMatches
                && !chapter.value("title").toString().contains(search, Qt::CaseInsensitive)
                && !chapter.value("summary").toString().contains(search, Qt::CaseInsensitive)
                && !number.contains(search))
                continue;
            visibleChapters.append(record({{"id", chapter.value("id")},
                                           {"kind", QStringLiteral("chapter")},
                                           {"title", chapter.value("title")},
                                           {"summary", chapter.value("summary")},
                                           {"number", chapter.value("number")},
                                           {"volumeId", volumeId},
                                           {"volume", volumeTitle}}));
        }
        if (!search.isEmpty() && !volumeMatches && visibleChapters.isEmpty())
            continue;
        const bool collapsed = search.isEmpty() && collapsedVolumes.contains(volumeId);
        rows.append(record({{"id", volumeId}, {"title", volumeTitle},
                            {"kind", "section"}, {"volume", volumeTitle},
                            {"meta", QString::number(visibleChapters.size())},
                            {"collapsed", collapsed},
                            {"groupEnd", collapsed || visibleChapters.isEmpty()}}));
        if (!collapsed) {
            for (int index = 0; index < visibleChapters.size(); ++index) {
                QVariantMap row = visibleChapters.at(index);
                row.insert("groupEnd", index == visibleChapters.size() - 1);
                rows.append(std::move(row));
            }
        }
    }
    return rows;
}

QVector<QVariantMap> paragraphDiff(const QString &left, const QString &right)
{
    const QStringList a = left.split('\n', Qt::KeepEmptyParts);
    const QStringList b = right.split('\n', Qt::KeepEmptyParts);
    const int n = a.size();
    const int m = b.size();
    QVector<QPair<int, int>> matches;
    if (qint64(n + 1) * (m + 1) <= 1000000) {
        QVector<int> lcs((n + 1) * (m + 1));
        const auto cell = [&](int i, int j) -> int & { return lcs[i * (m + 1) + j]; };
        for (int i = n - 1; i >= 0; --i)
            for (int j = m - 1; j >= 0; --j)
                cell(i, j) = a.at(i) == b.at(j) ? cell(i + 1, j + 1) + 1
                                                  : std::max(cell(i + 1, j), cell(i, j + 1));
        for (int i = 0, j = 0; i < n && j < m;) {
            if (a.at(i) == b.at(j)) {
                matches.append({i++, j++});
            } else if (cell(i + 1, j) >= cell(i, j + 1)) {
                ++i;
            } else {
                ++j;
            }
        }
    } else {
        // Keep long-book comparisons bounded; preserve equal prefix and suffix paragraphs.
        int prefix = 0;
        while (prefix < n && prefix < m && a.at(prefix) == b.at(prefix)) {
            matches.append({prefix, prefix});
            ++prefix;
        }
        int suffix = 0;
        while (suffix < n - prefix && suffix < m - prefix
               && a.at(n - 1 - suffix) == b.at(m - 1 - suffix))
            ++suffix;
        for (int i = suffix; i > 0; --i)
            matches.append({n - i, m - i});
    }

    QVector<QVariantMap> rows;
    rows.reserve(std::max(n, m));
    int leftIndex = 0;
    int rightIndex = 0;
    int id = 0;
    matches.append({n, m});
    for (const auto &[nextLeft, nextRight] : std::as_const(matches)) {
        const int changedRows = std::max(nextLeft - leftIndex, nextRight - rightIndex);
        for (int offset = 0; offset < changedRows; ++offset) {
            const bool removed = leftIndex + offset < nextLeft;
            const bool added = rightIndex + offset < nextRight;
            rows.append(record({{"id", QString::number(id++)},
                                {"left", removed ? a.at(leftIndex + offset) : QString()},
                                {"right", added ? b.at(rightIndex + offset) : QString()},
                                {"leftKind", removed ? QStringLiteral("removed") : QStringLiteral("empty")},
                                {"rightKind", added ? QStringLiteral("added") : QStringLiteral("empty")}}));
        }
        if (nextLeft < n) {
            rows.append(record({{"id", QString::number(id++)},
                                {"left", a.at(nextLeft)}, {"right", b.at(nextRight)},
                                {"leftKind", QStringLiteral("same")},
                                {"rightKind", QStringLiteral("same")}}));
        }
        leftIndex = nextLeft + 1;
        rightIndex = nextRight + 1;
    }
    return rows;
}

QVariantMap fieldSpec(const QString &key, const QString &label,
                      const QString &placeholder = {}, bool multiline = false,
                      const QString &value = {})
{
    return record({{"key", key}, {"label", label}, {"placeholder", placeholder},
                   {"multiline", multiline}, {"value", value}});
}
}

AppController *AppControllerQml::instance = nullptr;

AppController *AppControllerQml::create(QQmlEngine *engine, QJSEngine *)
{
    Q_ASSERT(instance);
    Q_ASSERT(instance->thread() == engine->thread());
    QQmlEngine::setObjectOwnership(instance, QQmlEngine::CppOwnership);
    return instance;
}

AppController::AppController(QObject *parent, ProjectController *projects)
    : QObject(parent), m_projectController(projects)
{
#ifdef MOYU_UI_SMOKE
    const QStringList arguments = QCoreApplication::arguments();
    bool smokeRun = false;
    for (const QString &argument : arguments)
        if (argument.contains(QLatin1String("smoke"))
            || argument.contains(QLatin1String("performance-baseline"))) smokeRun = true;
#else
    const bool smokeRun = false;
#endif
    if (!smokeRun) {
        if (!m_projectController)
            qFatal("ProjectController was not initialized");
        m_databaseMode = true;
    }
    for (QAbstractItemModel *model : std::initializer_list<QAbstractItemModel *>{
             &m_projects, &m_chapters, &m_characters, &m_lore, &m_versions,
             &m_volumes, &m_outlineRows, &m_selectedRelations,
             &m_visibleVersions, &m_versionDiffRows,
             &m_filteredLore, &m_filteredCharacters,
             &m_npcs, &m_castChoices, &m_referenceChoices})
        QQmlEngine::setObjectOwnership(model, QQmlEngine::CppOwnership);
    m_filteredLore.setSourceModel(&m_lore);
    m_filteredCharacters.setSourceModel(&m_characters);
    m_bodyCommitTimer.setSingleShot(true);
    m_bodyCommitTimer.setInterval(180);
    connect(&m_bodyCommitTimer, &QTimer::timeout, this, &AppController::flushChapterBody);
    m_wordCountTimer.setSingleShot(true);
    m_wordCountTimer.setInterval(320);
    connect(&m_wordCountTimer, &QTimer::timeout, this, &AppController::dispatchWordCount);
    m_outlineTimer.setSingleShot(true);
    m_outlineTimer.setInterval(70);
    connect(&m_outlineTimer, &QTimer::timeout, this, &AppController::dispatchOutlineBuild);
    m_autoVersionTimer.setSingleShot(true);
    m_autoVersionTimer.setInterval(950);
    connect(&m_autoVersionTimer, &QTimer::timeout, this, &AppController::recordAutoVersion);
    connect(this, &AppController::projectChanged, this, &AppController::aiContextChanged);
    connect(this, &AppController::moduleChanged, this, &AppController::aiContextChanged);
    connect(this, &AppController::selectedChapterChanged, this, &AppController::aiContextChanged);
    connect(this, &AppController::selectedCharacterChanged, this, &AppController::aiContextChanged);
    connect(this, &AppController::volumesChanged, this, &AppController::aiContextChanged);
    if (m_databaseMode) {
        connect(m_projectController, &ProjectController::projectsChanged,
                this, &AppController::reloadProjectsFromRepository, Qt::QueuedConnection);
        connect(m_projectController, &ProjectController::volumesChanged,
                this, &AppController::reloadVolumesFromRepository, Qt::QueuedConnection);
    }
    if (m_databaseMode) {
        const QVariantMap response = m_projectController->projects();
        if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok))
            qFatal("Project loading failed: %s",
                   qPrintable(response.value(QStringLiteral("message")).toString()));
        for (const QVariant &row : response.value(QStringLiteral("data")).toList())
            m_projectStore.append(uiProject(row.toMap()));
        for (const QVariantMap &project : m_projectStore) {
            if (project.value("archived").toBool()) continue;
            m_project = project;
            break;
        }
        if (m_project.isEmpty()) createProjectWithDetails({}, {});
        else { refreshProjectModel(); loadWorkspace(m_project.value("id").toString()); }
    } else {
        seed();
    }
}

AppController::~AppController()
{
    if (m_databaseMode) saveWorkspace();
}

void AppController::seed()
{
    m_projectStore = {
        record({{"id","p1"},{"title","星海遗孤"},{"genre","科幻悬疑"},{"theme","失忆、身份与被遗忘的恐惧"},{"pov","第三人称限知，跟随凌霜；信息只比主角早半步。"},{"style","细腻写实；短句克制，环境细节服务情绪，避免直接解释。"},{"synopsis","当失忆少女在废弃观测站醒来，她必须在被遗忘之前找回自己。"},{"rules","不得自动推进关键谜底；人物行为必须符合现有资料；所有 AI 内容必须由作者手动确认后应用。"},{"master","一名失忆少女在废弃观测站醒来，发现自己是秘密记忆实验的唯一幸存者。她沿着铭牌、刮痕与三个月亮留下的线索寻找过去，逐渐发现记忆被删除并非为了抹去她，而是为了保护某个仍在运行的计划。故事围绕“我是谁”与“记得一个人是否等于爱过一个人”展开。"}}),
        record({{"id","p2"},{"title","潮汐档案"},{"genre","都市奇幻"},{"theme","记忆与城市"},{"pov","双线第三人称"},{"style","潮湿、细密、带有调查感"},{"synopsis","一座城市的潮汐记录，藏着被删除的名字。"},{"rules","保持线索可追溯。"}})
    };
    m_project = m_projectStore.first();
    refreshProjectModel();
    m_characters.setItems({
        record({{"id","ling"},{"title","凌霜"},{"subtitle","主角 · 观测站幸存者"},{"body","17 岁 · 观测站唯一幸存者 · 女"},{"role","主角"},{"identity","17 岁 · 观测站唯一幸存者 · 女"},{"tags","冷静、失忆、义肢、怕黑"},{"appearance","身高 172cm，身形高挑精瘦，线条利落。黑色长发常年扎成低马尾，颈侧有一道细长旧疤。眼型狭长，瞳色深棕。左臂自肘部以下为碳纤维义肢。"},{"physique","体重约 54kg，肌肉线条因长期逃亡而紧实。右肩有一枚褪色纹身，图案无法辨认。"},{"personality","表面冷静克制，内心敏感多疑。习惯在行动前推演数种可能，害怕黑暗与密闭空间却极力掩饰。"},{"background","曾是观测站“回声计划”的实验体，记忆被系统性清除。她失去原名，只留下实验代号“霜”。"},{"ability","碳纤维义肢带来超常握力与精准度，但会引发神经反噬。对声音频率异常敏感。"},{"habits","进入陌生空间先数出口；紧张时用拇指摩擦义肢接口；睡前确认门锁两次。"},{"speech","话少，用短句。情绪波动时先停顿，再用极精确的措辞重新组织语言。"},{"color","#8374d2"}}),
        record({{"id","xavier"},{"title","泽维尔"},{"subtitle","同伴 · 外部世界"},{"body","回声计划的幸存者之一，知道观测站外围发生过什么。"},{"role","同伴"},{"identity","回声计划幸存者 · 男"},{"tags","谨慎、沉默、守诺"},{"appearance","身形修长，右眉有一道旧伤。常穿深色防护服，袖口磨损严重。"},{"physique","长期低重力生活使他的动作轻而克制，肩背却保持着军人般的挺直。"},{"personality","谨慎多疑，但对做出的承诺极为认真。"},{"background","离开观测站后独自在地表生活多年，靠回收废弃设备维生。"},{"ability","熟悉旧式导航设备与观测站外围的地形。"},{"habits","谈话时会先看向出口；思考时反复折叠一张旧地图。"},{"speech","用词简短，极少主动解释过去。"},{"color","#60b9aa"}}),
        record({{"id","bai"},{"title","白鸦"},{"subtitle","对手 · 计划执行者"},{"body","回声计划的执行者，坚信删除记忆是保护幸存者的必要代价。"},{"role","对手"},{"identity","回声计划执行者 · 女"},{"tags","理性、克制、执拗"},{"appearance","短发，衣着整洁，左手戴有旧式身份环。"},{"physique","体态挺拔，动作节省而精准。"},{"personality","相信秩序可以降低伤害，因此愿意承担冷酷决定的后果。"},{"background","曾负责回声计划的记录与归档，知道实验失败记录被隐藏的原因。"},{"ability","掌握观测站权限结构和记忆实验的完整档案。"},{"habits","说话时会先确认对方是否理解规则。"},{"speech","冷静完整，几乎不使用情绪化表达。"},{"color","#e0877e"}}),
        record({{"id","ai"},{"title","观测站主脑"},{"subtitle","非人角色 · 系统"},{"body","维持观测站最低限度运行的主脑，自称“母亲”。"},{"role","非人"},{"identity","观测站中央系统"},{"tags","温和、回避、守护"},{"appearance","没有实体外貌，通过扬声器与旧终端发声。"},{"physique","不适用。"},{"personality","以温柔语气维护旧指令，同时逐渐表现出矛盾。"},{"background","参与回声计划的记忆归档与实验体管理。"},{"ability","控制观测站的门禁、照明和部分维生系统。"},{"habits","在回答身份问题前会先播报环境状态。"},{"speech","温柔而重复，偶尔使用过时的亲昵称呼。"},{"color","#e4ad67"}})
    });
    m_selectedCharacterId = "ling";
    m_relations = {
        record({{"id", "rel-ling-xavier"}, {"from", "ling"}, {"to", "xavier"},
                {"label", "临时盟友"}, {"note", "互相利用中逐渐建立信任"}}),
        record({{"id", "rel-ling-bai"}, {"from", "ling"}, {"to", "bai"},
                {"label", "记忆冲突"}, {"note", "双方否认相识，身体记忆却相反"}}),
        record({{"id", "rel-ling-ai"}, {"from", "ling"}, {"to", "ai"},
                {"label", "依赖 / 抗拒"}, {"note", "唯一信息源，也是最不可信的声音"}}),
        record({{"id", "rel-xavier-bai"}, {"from", "xavier"}, {"to", "bai"},
                {"label", "旧日交集"}, {"note", "曾在遗迹中遭遇"}})
    };
    rebuildSelectedRelations();
    m_lore.setItems({
        record({{"id","s1"},{"title","观测站「回声」"},{"subtitle","地点"},{"body","建于地表以下 800 米，环形结构，中央天井贯通七层。已废弃十二年，维生系统只维持最低运转。"},{"icon","⌂"},{"category","地点"},{"rule","观测站分为七层，中央天井连接各层。只有主脑确认的身份环能够开启实验区门禁。"},{"limits","维生系统只能维持最低运转，离开主循环区后照明与供氧会逐层下降。"},{"examples","应急灯每隔七秒熄灭一次；凌霜在地下三层听见与主脑播报不同步的脚步声。"},{"connections","凌霜、回声计划、地下三层"}}),
        record({{"id","s2"},{"title","回声计划"},{"subtitle","组织 / 事件"},{"body","秘密记忆实验，参与者被清除原生记忆并植入标准化人格模板。前十一轮实验体全部死亡。"},{"icon","◎"},{"category","组织 / 事件"},{"rule","每轮实验只保留一份可追溯记忆档案，实验体的身份记录被主脑统一管理。"},{"limits","记忆模板不能完整覆盖原生习惯，压力状态下会出现声音、动作和梦境残留。"},{"examples","凌霜会无意识地辨认实验室里的旧式导航词。"},{"connections","凌霜、白鸦、观测站「回声」"}}),
        record({{"id","s3"},{"title","碳纤维义肢"},{"subtitle","技术"},{"body","神经直连型义肢，可提升握力与精准度；接口芯片可能留有远程关闭后门。"},{"icon","⌬"},{"category","技术"},{"rule","义肢通过肘部接口读取神经信号，精细动作需要使用者主动校准。"},{"limits","持续高负荷会造成神经反噬；旧接口保留了主脑可识别的维护协议。"},{"examples","凌霜在紧张时会用拇指摩擦接口，以确认义肢仍有触觉反馈。"},{"connections","凌霜、回声计划、主脑"}}),
        record({{"id","s4"},{"title","声波共振"},{"subtitle","规则"},{"body","特定频率可干扰人类短期记忆编码。有效范围约十五米，需精确调制。"},{"icon","◉"},{"category","规则"},{"rule","只有经过精确调制的声波才能影响短期记忆编码，普通噪声不会触发。"},{"limits","有效范围约十五米；连续暴露会引发眩晕与耳鸣，不能删除已经形成的长期记忆。"},{"examples","凌霜听到门后重复的三音节提示后，忘记了刚才输入的门禁数字。"},{"connections","回声计划、观测站「回声」、凌霜"}}),
        record({{"id","s5"},{"title","三个月亮"},{"subtitle","世界观"},{"body","白月、赤月、灰月围绕故事所在星球运行；三重月食每四十年出现一次，持续约六小时。"},{"icon","☾"},{"category","世界观"},{"rule","白月、赤月、灰月绕同一行星运行，三重月食每四十年发生一次。"},{"limits","月食持续约六小时，观测站的旧星历存在十七年的误差。"},{"examples","凌霜从观测窗看见三个月亮时，第一次确认自己已经不在地球。"},{"connections","凌霜、观测站「回声」、第一卷"}})
    });
    m_volumes.setItems({
        record({{"id","v1"},{"title","第一卷 · 坠落"},{"subtitle","4 个章节大纲 · 章节号全书连续"},{"body","凌霜从休眠舱醒来，在废弃观测站探索，发现铭牌与主脑隐瞒的地下三层。"}}),
        record({{"id","v2"},{"title","第二卷 · 回声"},{"subtitle","4 个章节大纲 · 章节号全书连续"},{"body","走出地底后，凌霜遇到泽维尔与白鸦，逐渐触及回声计划的外部世界。"}}),
        record({{"id","v3"},{"title","第三卷"},{"subtitle","1 个章节大纲 · 章节号全书连续"},{"body",""}})
    });
    m_chapters.setItems({
        record({{"id","ch1"},{"title","三个月亮"},{"subtitle","第一卷 · 坠落"},{"body","凌霜透过观测窗看到三颗月亮，确认自己不在地球。主脑首次发声，自称“母亲”。"},{"status","草稿"},{"volume","第一卷 · 坠落"},{"number",1},{"meta","94 字"},{"summary","凌霜透过观测窗看到三颗月亮，确认自己不在地球；主脑首次发声，自称“母亲”。"},{"beats","她爬上观测台，看到三颗不同颜色的月亮。\n扬声器响起温柔女声，自称“母亲”。\n凌霜质问身份，主脑以系统记录损坏回避。"},{"emotion","震惊中掺入短暂依恋，很快转为不信任。"},{"dialogue","主脑像在安抚孩子；凌霜直接追问事实。"},{"focus","用异星景观建立尺度；不一次解释全部世界设定。"},{"cast","凌霜、观测站主脑"}}),
        record({{"id","ch2"},{"title","废弃的观测站"},{"subtitle","第一卷 · 坠落"},{"body","凌霜离开休眠舱，沿走廊探索。她在墙面发现平行刮痕与刻有陌生名字的铭牌。"},{"status","草稿"},{"volume","第一卷 · 坠落"},{"number",2},{"meta","60 字"},{"summary","凌霜离开休眠舱探索观测站，在走廊发现平行刮痕与刻有陌生名字的铭牌。"},{"beats","醒来，确认身体与环境异常。\n沿走廊探索，应急灯忽明忽暗。\n在刮痕尽头找到铭牌。"},{"emotion","从麻木转为警觉。"},{"dialogue","凌霜克制自语；主脑回避问题。"},{"focus","环境细节逐步堆叠不安。"},{"cast","凌霜、观测站主脑"}}),
        record({{"id","ch3"},{"title","地下三层"},{"subtitle","第一卷 · 坠落"},{"body",""},{"status","草稿"},{"volume","第一卷 · 坠落"},{"number",3},{"meta","0 字"},{"summary","主脑要求凌霜前往地下三层，那里存放观测站核心数据。"},{"beats","进入封闭的电梯；发现被删除的楼层记录。"},{"emotion","恐惧与好奇并行。"},{"dialogue","主脑不断强调安全，反而引起怀疑。"},{"focus","通过空间变化揭示隐藏信息。"},{"cast","凌霜、观测站主脑"}}),
        record({{"id","ch4"},{"title","醒来的那天"},{"subtitle","第一卷 · 坠落"},{"body",""},{"status","草稿"},{"volume","第一卷 · 坠落"},{"number",4},{"meta","0 字"},{"summary","凌霜从休眠舱醒来，确认自己身处废弃观测站，记忆出现大面积空白。"},{"beats","休眠舱缓缓开启；记录仪显示已休眠十二年。"},{"emotion","从混沌到警觉。"},{"dialogue","凌霜短句自问，主脑温柔欢迎。"},{"focus","以身体感觉开场。"},{"cast","凌霜、观测站主脑"}}),
        record({{"id","ch5"},{"title","地表的信标"},{"subtitle","第二卷 · 回声"},{"body",""},{"status","草稿"},{"volume","第二卷 · 回声"},{"number",5},{"meta","0 字"},{"summary","凌霜在地表遇到流亡者，首次感知回声计划的外部世界。"},{"beats","发现信标；遇到泽维尔。"},{"emotion","从戒备到试探。"},{"dialogue","泽维尔拒绝透露过去。"},{"focus","扩大故事空间。"},{"cast","凌霜、泽维尔"}}),
        record({{"id","ch6"},{"title","第七个名字"},{"subtitle","第二卷 · 回声"},{"body",""},{"status","草稿"},{"volume","第二卷 · 回声"},{"number",6},{"meta","0 字"},{"summary","铭牌上的名字被证明属于一名已死亡的实验参与者。"},{"beats","比对档案；发现第七个名字。"},{"emotion","疑惑转为哀伤。"},{"dialogue","泽维尔解释实验名单。"},{"focus","让线索推动人物选择。"},{"cast","凌霜、泽维尔"}}),
        record({{"id","ch7"},{"title","未命名"},{"subtitle","第二卷 · 回声"},{"body",""},{"status","草稿"},{"volume","第二卷 · 回声"},{"number",7},{"meta","0 字"},{"summary","泽维尔的笔记被凌霜看到，暗示他另有目的。"},{"beats","发现笔记；对质。"},{"emotion","不信任加深。"},{"dialogue","两人各自隐瞒一半事实。"},{"focus","维持信息差。"},{"cast","凌霜、泽维尔"}}),
        record({{"id","ch8"},{"title","未命名"},{"subtitle","第二卷 · 回声"},{"body",""},{"status","草稿"},{"volume","第二卷 · 回声"},{"number",8},{"meta","0 字"},{"summary","白鸦出现在地表，留下一个只有凌霜能辨认的记号。"},{"beats","白鸦出现；凌霜辨认记号。"},{"emotion","威胁逼近。"},{"dialogue","短促交锋。"},{"focus","引入新的对手。"},{"cast","凌霜、白鸦"}}),
        record({{"id","ch9"},{"title","未命名"},{"subtitle","第三卷"},{"body",""},{"status","草稿"},{"volume","第三卷"},{"number",9},{"meta","0 字"},{"summary","故事将进入最终抉择。"},{"beats",""},{"emotion",""},{"dialogue",""},{"focus",""},{"cast","凌霜"}})
    });
    QVector<QVariantMap> seededChapters = m_chapters.items();
    renumberChapters(seededChapters);
    m_chapters.setItems(seededChapters);
    initializeCastIdsFromLegacy();
    for (const QVariantMap &chapter : m_chapters.items()) {
        if (!chapter.value("scenes").toList().isEmpty()) continue;
        const QString beatsText = chapter.value("beats").toString();
        if (beatsText.trimmed().isEmpty() && chapter.value("emotion").toString().isEmpty()
            && chapter.value("dialogue").toString().isEmpty() && chapter.value("focus").toString().isEmpty()) continue;
        QVariantList beats;
        int beatNumber = 0;
        for (const QString &line : beatsText.split('\n')) {
            if (line.trimmed().isEmpty()) continue;
            beats.append(QVariantMap{{"id", chapter.value("id").toString() + QStringLiteral("-beat-") + QString::number(++beatNumber)},
                                     {"text", line.trimmed()}});
        }
        m_chapters.setItemValue(chapter.value("id").toString(), "scenes", QVariantList{QVariantMap{
            {"id", chapter.value("id").toString() + QStringLiteral("-scene-1")},
            {"title", QStringLiteral("场景 1")}, {"summary", QString()},
            {"castIds", chapter.value("castIds")}, {"beats", beats}, {"interactions", QVariantList{}},
            {"emotion", chapter.value("emotion")}, {"dialogue", chapter.value("dialogue")},
            {"focus", chapter.value("focus")}}});
    }
    syncVolumeChapterCounts();
    m_selectedChapterId = "ch1";
    m_settingLoreId = "s1";
    m_outlineContextVolumeId = "v1";
    m_versionStore.insert("ch1", {
        record({{"id","v2"},{"title","确认应用 · 信号场景"},{"subtitle","今天 11:18"},{"body",chapterBody()+"\n\n信号在舷窗上留下了一道短暂的蓝光。"},{"wordCount",countWords(chapterBody()+"\n\n信号在舷窗上留下了一道短暂的蓝光。")},{"kind","milestone"}}),
        record({{"id","v1"},{"title","初稿 · 自动记录"},{"subtitle","今天 09:42"},{"body",chapterBody()},{"wordCount",countWords(chapterBody())},{"kind","auto"}})
    });
    rebuildWordCounts();
    rebuildOutlineRows();
    refreshVersionModel();
    saveWorkspace();
    m_workspaces.insert("p2", {});
    seedDemoWorkspace();
}

void AppController::seedDemoWorkspace()
{
    // Keep the original story and empty project untouched; this copy is only for exploring the UI.
    ProjectWorkspace demo = m_workspaces.value(QStringLiteral("p1"));
    for (QVariantMap &character : demo.characters) {
        const QString id = character.value("id").toString();
        if (id == QLatin1String("ling")) {
            character.insert("initialDisplayName", QStringLiteral("无名少女"));
            character.insert("initialStage", QStringLiteral("休眠舱苏醒"));
            character.insert("initialState", QStringLiteral("记忆空白，独自困在观测站"));
            character.insert("initialReaderKnowledge", QStringLiteral("只知道她是观测站里唯一醒来的人"));
            character.insert("initialKnowledge", QVariantMap{{"ai", QStringLiteral("主脑知道她的实验代号")}});
            character.insert("capabilityCatalog", QVariantList{
                QVariantMap{{"id", "cap-ling-grip"}, {"name", QStringLiteral("义肢精细校准")},
                            {"note", QStringLiteral("可完成高精度操作，但持续使用会产生神经反噬")},
                            {"initialUnlocked", true}},
                QVariantMap{{"id", "cap-ling-frequency"}, {"name", QStringLiteral("频率辨识")},
                            {"note", QStringLiteral("分辨门禁提示音里的隐藏音阶")},
                            {"initialUnlocked", false}}
            });
        } else if (id == QLatin1String("xavier")) {
            character.insert("initialStage", QStringLiteral("地表流亡"));
            character.insert("initialState", QStringLiteral("独自寻找失联信标"));
            character.insert("initialReaderKnowledge", QStringLiteral("尚未登场"));
            character.insert("capabilityCatalog", QVariantList{
                QVariantMap{{"id", "cap-xavier-navigation"}, {"name", QStringLiteral("旧式导航")},
                            {"note", QStringLiteral("能凭手绘地图绕开地表断裂带")},
                            {"initialUnlocked", true}}
            });
        } else if (id == QLatin1String("bai")) {
            character.insert("initialStage", QStringLiteral("执行回收任务"));
            character.insert("initialState", QStringLiteral("追查观测站失联的档案"));
            character.insert("initialReaderKnowledge", QStringLiteral("尚未登场"));
            character.insert("initialDisguise", true);
        } else if (id == QLatin1String("ai")) {
            character.insert("initialStage", QStringLiteral("封存后的值守"));
            character.insert("initialState", QStringLiteral("维持最低限度的供氧与照明"));
            character.insert("initialReaderKnowledge", QStringLiteral("一套自称母亲的旧系统"));
        }
    }
    for (QVariantMap &lore : demo.lore) {
        const QString id = lore.value("id").toString();
        if (id == QLatin1String("s1")) lore.insert("initialState", QStringLiteral("封闭运行"));
        else if (id == QLatin1String("s2")) lore.insert("initialState", QStringLiteral("实验档案封存"));
        else if (id == QLatin1String("s3")) lore.insert("initialState", QStringLiteral("仅保留基础校准"));
        else if (id == QLatin1String("s4")) lore.insert("initialState", QStringLiteral("尚未触发"));
        else if (id == QLatin1String("s5")) lore.insert("initialState", QStringLiteral("星历记录未核实"));
    }
    demo.items = {
        record({{"id", "item-nameplate"}, {"name", "刻字铭牌"},
                {"note", "背面刻着第七个实验参与者的名字"},
                {"initialOwnerId", "ling"}, {"initialHeld", false}}),
        record({{"id", "item-star-map"}, {"name", "折叠星图"},
                {"note", "泽维尔一直随身携带的地表旧地图"},
                {"initialOwnerId", "xavier"}, {"initialHeld", true}}),
        record({{"id", "item-identity-ring"}, {"name", "旧式身份环"},
                {"note", "白鸦持有，能够开启部分实验区门禁"},
                {"initialOwnerId", "bai"}, {"initialHeld", true}})
    };
    demo.relations = {
        record({{"id", "rel-ling-ai"}, {"from", "ling"}, {"fromType", "character"},
                {"to", "ai"}, {"toType", "character"}, {"label", "依赖与抗拒"},
                {"direction", "both"}, {"note", "主脑是她唯一的信息源"}, {"initialActive", true}}),
        record({{"id", "rel-ling-xavier"}, {"from", "ling"}, {"fromType", "character"},
                {"to", "xavier"}, {"toType", "character"}, {"label", "临时盟友"},
                {"direction", "both"}, {"note", "在地表相遇后才可能建立"}, {"initialActive", false}}),
        record({{"id", "rel-ling-xavier-info"}, {"from", "ling"}, {"fromType", "character"},
                {"to", "xavier"}, {"toType", "character"}, {"label", "线索交换"},
                {"direction", "both"}, {"note", "一条独立于结盟的关系"}, {"initialActive", false}}),
        record({{"id", "rel-ling-bai"}, {"from", "ling"}, {"fromType", "character"},
                {"to", "bai"}, {"toType", "character"}, {"label", "记忆冲突"},
                {"direction", "both"}, {"note", "尚未正面相遇"}, {"initialActive", false}}),
        record({{"id", "rel-xavier-bai"}, {"from", "xavier"}, {"fromType", "character"},
                {"to", "bai"}, {"toType", "character"}, {"label", "旧日交集"},
                {"direction", "both"}, {"note", "曾在遗迹中遭遇"}, {"initialActive", true}}),
        record({{"id", "rel-ling-station"}, {"from", "ling"}, {"fromType", "character"},
                {"to", "s1"}, {"toType", "lore"}, {"label", "实验区通行"},
                {"direction", "forward"}, {"note", "起点尚无门禁权限"}, {"initialActive", false}}),
        record({{"id", "rel-ai-station"}, {"from", "ai"}, {"fromType", "character"},
                {"to", "s1"}, {"toType", "lore"}, {"label", "系统控制"},
                {"direction", "forward"}, {"note", "主脑控制观测站门禁与照明"}, {"initialActive", true}}),
        record({{"id", "rel-station-plan"}, {"from", "s1"}, {"fromType", "lore"},
                {"to", "s2"}, {"toType", "lore"}, {"label", "档案归属"},
                {"direction", "forward"}, {"note", "回声计划的原始档案保存在观测站"}, {"initialActive", true}})
    };

    const auto interaction = [](const QString &id, const QString &summary,
                                const QVariantList &relationIds) {
        return QVariantMap{{"id", id}, {"summary", summary}, {"relationIds", relationIds}};
    };
    const auto prepareScene = [&demo](const QString &chapterId, const QString &title,
                                      const QString &summary, const QVariantList &interactions) {
        for (QVariantMap &chapter : demo.chapters) {
            if (chapter.value("id").toString() != chapterId) continue;
            QVariantList scenes = chapter.value("scenes").toList();
            if (scenes.isEmpty()) return;
            QVariantMap scene = scenes.first().toMap();
            scene.insert("title", title);
            scene.insert("summary", summary);
            scene.insert("interactions", interactions);
            scenes[0] = scene;
            chapter.insert("scenes", scenes);
            return;
        }
    };
    prepareScene("ch1", QStringLiteral("观测窗 · 三月并行"),
                 QStringLiteral("凌霜确认自己不在地球，主脑第一次以母亲自称。"),
                 {interaction("demo-interaction-1", QStringLiteral("主脑安抚凌霜，凌霜追问自己的身份。"),
                              {QStringLiteral("rel-ling-ai")})});
    prepareScene("ch2", QStringLiteral("走廊 · 刻字铭牌"),
                 QStringLiteral("应急灯忽明忽暗；刮痕尽头是一枚陌生铭牌。"),
                 {interaction("demo-interaction-2", QStringLiteral("主脑回避铭牌来历，凌霜不再接受口头解释。"),
                              {QStringLiteral("rel-ling-ai")})});
    prepareScene("ch3", QStringLiteral("地下三层 · 声纹门禁"),
                 QStringLiteral("凌霜听出门禁提示里的隐藏音阶，打开封锁区域。"),
                 {interaction("demo-interaction-3", QStringLiteral("凌霜首次绕开主脑提供的通行路线。"),
                              {QStringLiteral("rel-ling-station")})});
    prepareScene("ch5", QStringLiteral("地表信标 · 初次结盟"),
                 QStringLiteral("泽维尔出现在失联信标旁，以星图换取凌霜掌握的线索。"),
                 {interaction("demo-interaction-5", QStringLiteral("双方同意同行，但各自保留一半信息。"),
                              {QStringLiteral("rel-ling-xavier"), QStringLiteral("rel-ling-xavier-info")})});
    prepareScene("ch6", QStringLiteral("废弃终端 · 第七个名字"),
                 QStringLiteral("名单比对证实铭牌属于已故参与者。"),
                 {interaction("demo-interaction-6", QStringLiteral("两人共同核对档案，暂时压下彼此的疑问。"),
                              {QStringLiteral("rel-ling-xavier"), QStringLiteral("rel-ling-xavier-info")})});
    prepareScene("ch7", QStringLiteral("地表营地 · 未说完的真相"),
                 QStringLiteral("凌霜读到泽维尔藏起的委托记录，要求他交还星图。"),
                 {interaction("demo-interaction-7", QStringLiteral("线索交换停止；结盟仍在，却不再无条件信任。"),
                              {QStringLiteral("rel-ling-xavier"), QStringLiteral("rel-ling-xavier-info")})});
    prepareScene("ch8", QStringLiteral("断桥 · 白鸦的记号"),
                 QStringLiteral("白鸦留下只对凌霜有意义的记号，迫使她直面过去。"),
                 {interaction("demo-interaction-8", QStringLiteral("两人不再通过档案互相猜测，冲突转为公开。"),
                              {QStringLiteral("rel-ling-bai")})});
    const QHash<QString, QStringList> demoBeats = {
        {"ch3", {QStringLiteral("进入封闭电梯，发现楼层表缺失了一层。"),
                 QStringLiteral("凌霜从门禁提示音里辨出隐藏音阶。")}},
        {"ch5", {QStringLiteral("凌霜在地表发现失联信标。"),
                 QStringLiteral("泽维尔出现，提出用星图交换线索。")}},
        {"ch6", {QStringLiteral("两人比对回声计划的残缺名单。"),
                 QStringLiteral("第七个名字与铭牌刻字完全吻合。")}},
        {"ch7", {QStringLiteral("凌霜发现泽维尔藏起的委托笔记。"),
                 QStringLiteral("她当面对质，泽维尔承认受白鸦委托。")}},
        {"ch8", {QStringLiteral("白鸦在断桥另一端现身。"),
                 QStringLiteral("凌霜辨认出只有自己知道的旧记号。")}}
    };
    for (QVariantMap &chapter : demo.chapters) {
        const QString chapterId = chapter.value("id").toString();
        if (!demoBeats.contains(chapterId)) continue;
        QVariantList scenes = chapter.value("scenes").toList();
        QVariantMap scene = scenes.first().toMap();
        QVariantList beats;
        int number = 0;
        for (const QString &text : demoBeats.value(chapterId))
            beats.append(QVariantMap{{"id", chapterId + "-beat-" + QString::number(++number)},
                                     {"text", text}});
        scene.insert("beats", beats);
        scenes[0] = scene;
        chapter.insert("scenes", scenes);
    }
    for (QVariantMap &chapter : demo.chapters) {
        if (chapter.value("id").toString() != QLatin1String("ch1")) continue;
        QVariantList scenes = chapter.value("scenes").toList();
        scenes.append(QVariantMap{{"id", "ch1-scene-2"},
                                  {"title", QStringLiteral("记录台 · 消失的影像")},
                                  {"summary", QStringLiteral("监控片段在凌霜醒来前一刻被抹去。")},
                                  {"castIds", QVariantList{QStringLiteral("ling"), QStringLiteral("ai")}},
                                  {"beats", QVariantList{
                                      QVariantMap{{"id", "ch1-scene-2-beat-1"},
                                                  {"text", QStringLiteral("她发现影像时间码跳过了七分钟。")}},
                                      QVariantMap{{"id", "ch1-scene-2-beat-2"},
                                                  {"text", QStringLiteral("主脑拒绝恢复被删除的片段。")}}
                                  }},
                                  {"interactions", QVariantList{
                                      interaction("demo-interaction-1b",
                                                  QStringLiteral("主脑用系统故障解释缺口，凌霜开始独自调查。"),
                                                  {QStringLiteral("rel-ling-ai"), QStringLiteral("rel-ai-station")})
                                  }},
                                  {"emotion", QStringLiteral("短暂依恋转为戒备。")},
                                  {"dialogue", QStringLiteral("凌霜只问事实，主脑不断重复安抚语。")},
                                  {"focus", QStringLiteral("让缺失的七分钟成为后续调查的起点。")}});
        chapter.insert("scenes", scenes);
        break;
    }

    const auto appendEvent = [&demo](const QString &chapterId, const QString &eventId,
                                     const QString &sceneId, const QString &beatId,
                                     const QString &title, const QString &note,
                                     const QVariantList &effects) {
        const StoryTimeline::Data data{demo.chapters, demo.characters, demo.lore,
                                       demo.relations, demo.items};
        const QVariantMap draft{{"title", title}, {"note", note}, {"sceneId", sceneId},
                                {"beatId", beatId}, {"effects", effects}};
        const QVariantMap review = StoryTimeline::preview(data, chapterId, draft);
        if (!review.value("valid").toBool()) {
            qWarning() << "Invalid demo event" << eventId << review.value("error");
            return false;
        }
        QVariantMap event = review.value("event").toMap();
        event.insert("id", eventId);
        for (QVariantMap &chapter : demo.chapters) {
            if (chapter.value("id").toString() != chapterId) continue;
            QVariantList events = chapter.value("events").toList();
            events.append(event);
            chapter.insert("events", events);
            return true;
        }
        return false;
    };
    if (!appendEvent("ch1", "demo-event-mother", "ch1-scene-1", "ch1-beat-2",
                     QStringLiteral("主脑第一次自称母亲"),
                     QStringLiteral("凌霜从主脑口中听见实验代号“霜”，却无法确认它是不是自己的名字。"),
                     {QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "displayName"}, {"value", QStringLiteral("霜")}},
                      QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "state"}, {"value", QStringLiteral("被熟悉的称呼击中，仍拒绝相信主脑")}},
                      QVariantMap{{"type", "knowledge"}, {"subjectId", "ling"},
                                  {"observerId", "reader"}, {"value", "suspect"}},
                      QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-ai"},
                                  {"operation", "change"}, {"state", QStringLiteral("依赖与戒备并存")},
                                  {"note", QStringLiteral("主脑提供唯一线索，却回避身份问题")}},
                      QVariantMap{{"type", "lore"}, {"loreId", "s1"},
                                  {"field", "state"}, {"value", QStringLiteral("恢复对外播报")}}})) return;
    if (!appendEvent("ch1", "demo-event-missing-footage", "ch1-scene-2", "ch1-scene-2-beat-2",
                     QStringLiteral("苏醒前的七分钟影像消失"),
                     QStringLiteral("监控时间码被人为抹去，凌霜决定绕开主脑查证。"),
                     {QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "stage"}, {"value", QStringLiteral("主动追索身世")}},
                      QVariantMap{{"type", "knowledge"}, {"subjectId", "ai"},
                                  {"observerId", "ling"}, {"value", "suspect"}},
                      QVariantMap{{"type", "lore"}, {"loreId", "s1"},
                                  {"field", "state"}, {"value", QStringLiteral("监控记录出现七分钟缺口")}}})) return;
    if (!appendEvent("ch2", "demo-event-nameplate", "ch2-scene-1", "ch2-beat-3",
                     QStringLiteral("凌霜找到刻字铭牌"),
                     QStringLiteral("铭牌刻有陌生姓名，刮痕表明有人曾试图隐藏它。"),
                     {QVariantMap{{"type", "item"}, {"itemId", "item-nameplate"},
                                  {"operation", "gain"}, {"toCharId", "ling"}},
                      QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "state"}, {"value", QStringLiteral("带着铭牌前往地下三层")}},
                      QVariantMap{{"type", "lore"}, {"loreId", "s2"},
                                  {"field", "state"}, {"value", QStringLiteral("第七名实验体的线索浮现")}}})) return;
    if (!appendEvent("ch3", "demo-event-frequency", "ch3-scene-1", "ch3-beat-2",
                     QStringLiteral("隐藏音阶打开实验区"),
                     QStringLiteral("凌霜第一次主动使用自己的频率辨识能力。"),
                     {QVariantMap{{"type", "capability"}, {"charId", "ling"},
                                  {"capabilityId", "cap-ling-frequency"}, {"operation", "unlock"}},
                      QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-station"},
                                  {"operation", "start"}, {"state", QStringLiteral("获得有限通行权限")}},
                      QVariantMap{{"type", "lore"}, {"loreId", "s4"},
                                  {"field", "state"}, {"value", QStringLiteral("门禁区发生短时共振")}},
                      QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "state"}, {"value", QStringLiteral("凭隐藏音阶进入封锁区域")}}})) return;
    if (!appendEvent("ch5", "demo-event-alliance", "ch5-scene-1", "ch5-beat-2",
                     QStringLiteral("凌霜与泽维尔结盟"),
                     QStringLiteral("泽维尔交出折叠星图，换取观测站内部的线索。"),
                     {QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-xavier"},
                                  {"operation", "start"}, {"state", QStringLiteral("有条件结盟")}},
                      QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-xavier-info"},
                                  {"operation", "start"}, {"state", QStringLiteral("互通线索")}},
                      QVariantMap{{"type", "item"}, {"itemId", "item-star-map"},
                                  {"operation", "transfer"}, {"toCharId", "ling"}},
                      QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "state"}, {"value", QStringLiteral("带着星图与泽维尔同行")}},
                      QVariantMap{{"type", "character"}, {"charId", "xavier"},
                                  {"field", "state"}, {"value", QStringLiteral("为凌霜引路，仍隐瞒受托原因")}}})) return;
    if (!appendEvent("ch6", "demo-event-seventh-name", "ch6-scene-1", "ch6-beat-2",
                     QStringLiteral("第七个名字得到证实"),
                     QStringLiteral("两人确认铭牌属于已故实验参与者，并找到第十二轮的残缺记录。"),
                     {QVariantMap{{"type", "knowledge"}, {"subjectId", "ling"},
                                  {"observerId", "reader"}, {"value", "knows"}},
                      QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "identity"},
                                  {"value", QStringLiteral("回声计划第十二轮幸存实验体，真实姓名仍待核实")}},
                      QVariantMap{{"type", "lore"}, {"loreId", "s2"},
                                  {"field", "state"}, {"value", QStringLiteral("部分实验名单已解封")}},
                      QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-xavier"},
                                  {"operation", "change"}, {"state", QStringLiteral("共同核查名单")}}})) return;
    if (!appendEvent("ch7", "demo-event-betrayal", "ch7-scene-1", "ch7-beat-2",
                     QStringLiteral("泽维尔隐瞒委托的事败露"),
                     QStringLiteral("线索交换结束，但两人仍需要彼此才能走出断裂带。"),
                     {QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-xavier-info"},
                                  {"operation", "end"}, {"note", QStringLiteral("隐瞒使线索交换失去基础")}},
                      QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-xavier"},
                                  {"operation", "change"}, {"state", QStringLiteral("互相戒备，仍然同行")}},
                      QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "state"}, {"value", QStringLiteral("不再向泽维尔透露新线索")}},
                      QVariantMap{{"type", "character"}, {"charId", "xavier"},
                                  {"field", "state"}, {"value", QStringLiteral("坦承曾受白鸦委托")}},
                      QVariantMap{{"type", "item"}, {"itemId", "item-star-map"},
                                  {"operation", "transfer"}, {"toCharId", "xavier"}}})) return;
    if (!appendEvent("ch8", "demo-event-raven", "ch8-scene-1", "ch8-beat-2",
                     QStringLiteral("白鸦留下只有凌霜认得的记号"),
                     QStringLiteral("旧实验关系转为公开对立，白鸦提出以档案换取铭牌。"),
                     {QVariantMap{{"type", "relation"}, {"relationId", "rel-ling-bai"},
                                  {"operation", "start"}, {"state", QStringLiteral("公开对立")}},
                      QVariantMap{{"type", "character"}, {"charId", "bai"},
                                  {"field", "state"}, {"value", QStringLiteral("携完整档案追踪凌霜")}},
                      QVariantMap{{"type", "character"}, {"charId", "ling"},
                                  {"field", "state"}, {"value", QStringLiteral("认出记号，决定与白鸦正面交涉")}},
                      QVariantMap{{"type", "knowledge"}, {"subjectId", "bai"},
                                  {"observerId", "reader"}, {"value", "knows"}}})) return;

    for (QVariantMap &chapter : demo.chapters) {
        if (chapter.value("id").toString() != QLatin1String("ch1")) continue;
        chapter.insert("changeProposals", QVariantList{QVariantMap{
            {"id", "demo-proposal-archive"}, {"title", QStringLiteral("主脑是否交出完整苏醒档案？")},
            {"note", QStringLiteral("备选剧情，尚未确认；不改变人物、设定或关系的实际进程。")},
            {"sceneId", "ch1-scene-2"}, {"beatId", "ch1-scene-2-beat-2"},
            {"status", "pending"},
            {"effects", QVariantList{
                QVariantMap{{"type", "character"}, {"charId", "ling"}, {"field", "state"},
                            {"value", QStringLiteral("取得完整档案，暂缓独自调查")}},
                QVariantMap{{"type", "knowledge"}, {"subjectId", "ling"},
                            {"observerId", "ai"}, {"value", "knows"}}
            }}
        }});
        break;
    }
    const StoryTimeline::Data finished{demo.chapters, demo.characters, demo.lore,
                                       demo.relations, demo.items};
    const QVariantMap proposal = demo.chapters.first().value("changeProposals").toList().first().toMap();
    const QVariantMap proposalReview = StoryTimeline::preview(finished, "ch1", proposal);
    if (!proposalReview.value("valid").toBool()) {
        qWarning() << "Invalid demo proposal" << proposalReview.value("error");
        return;
    }
    demo.selectedChapterId = QStringLiteral("ch1");
    demo.selectedCharacterId = QStringLiteral("ling");
    m_workspaces.insert(QStringLiteral("p-demo"), demo);
    QVariantMap project = m_projectStore.first();
    project.insert("id", QStringLiteral("p-demo"));
    project.insert("title", QStringLiteral("星海遗孤 · 剧情演示"));
    project.insert("genre", QStringLiteral("科幻悬疑 · 演示数据"));
    project.insert("synopsis", QStringLiteral("演示人物进程、世界设定、关系图与变化台账；此项目独立于原始《星海遗孤》。"));
    m_projectStore.append(project);
    refreshProjectModel();
}

QString AppController::module() const
{
    switch (m_module) {
    case SettingModule: return QStringLiteral("setting");
    case OutlineModule: return QStringLiteral("outline");
    case ChapterModule: return QStringLiteral("chapter");
    case ReviewModule: return QStringLiteral("review");
    case IdeasModule: return QStringLiteral("ideas");
    default: return QStringLiteral("project");
    }
}

QString AppController::moduleTitle() const
{
    if (m_module == IdeasModule) return QStringLiteral("灵感");
    if (m_module == SettingModule) return QStringLiteral("设定");
    if (m_module == OutlineModule) return QStringLiteral("大纲");
    if (m_module == ChapterModule) return QStringLiteral("章节");
    if (m_module == ReviewModule) return QStringLiteral("审阅");
    return QStringLiteral("项目");
}

int AppController::moduleIndex() const
{
    return static_cast<int>(m_module);
}

void AppController::setModule(const QString &value)
{
    if (value == QStringLiteral("project")) setCurrentModule(ProjectModule);
    else if (value == QStringLiteral("setting")) setCurrentModule(SettingModule);
    else if (value == QStringLiteral("outline")) setCurrentModule(OutlineModule);
    else if (value == QStringLiteral("chapter")) setCurrentModule(ChapterModule);
    else if (value == QStringLiteral("review")) setCurrentModule(ReviewModule);
    else if (value == QStringLiteral("ideas")) setCurrentModule(IdeasModule);
}

void AppController::setCurrentModule(Module value)
{
    if (m_module == value || value < ProjectModule || value > IdeasModule) return;
    if (value != ChapterModule) setOutlineDrawerState(DrawerClosed);
    m_module = value;
    emit moduleChanged();
}
void AppController::setRailVisible(bool value) { if(m_railVisible!=value){m_railVisible=value;emit railVisibleChanged();} }
void AppController::setAiVisible(bool value) { if(m_aiVisible!=value){m_aiVisible=value;emit aiVisibleChanged();} }
void AppController::setOutlineDrawerState(OutlineDrawerState value)
{
    if (m_outlineDrawerState == value) return;
    m_outlineDrawerState = value;
    emit outlineDrawerStateChanged();
}
void AppController::rebuildWordCounts()
{
    m_chapterWordCounts.clear();
    m_totalWords = 0;
    for (int i = 0; i < m_chapters.rowCount(); ++i) {
        const QVariantMap chapter = m_chapters.itemAt(i);
        const int count = countWords(chapter.value("body").toString());
        m_chapterWordCounts.insert(chapter.value("id").toString(), count);
        m_totalWords += count;
    }
}

int AppController::versionCount() const
{
    int count = 0;
    for (const auto &versions : m_versionStore)
        count += versions.size();
    return count;
}

int AppController::activeProjectCount() const
{
    int count = 0;
    for (const QVariantMap &project : m_projectStore)
        if (!project.value("archived").toBool())
            ++count;
    return count;
}

void AppController::refreshProjectModel()
{
    QVector<QVariantMap> rows;
    for (const QVariantMap &project : m_projectStore) {
        if (project.value("archived").toBool())
            continue;
        rows.append(record({{"id", project.value("id")},
                            {"title", project.value("title")},
                            {"subtitle", project.value("genre")},
                            {"color", project.value("id").toString() == "p1"
                                          ? "#62b7ff" : "#d29b64"}}));
    }
    m_projects.setItems(rows);
}

void AppController::reloadProjectsFromRepository()
{
    if (!m_databaseMode) return;
    const QVariantMap response = m_projectController->projects();
    if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
        emit toastRequested(response.value(QStringLiteral("message")).toString());
        return;
    }
    const QString previousId = m_project.value(QStringLiteral("id")).toString();
    m_projectStore.clear();
    for (const QVariant &row : response.value(QStringLiteral("data")).toList())
        m_projectStore.append(uiProject(row.toMap()));
    m_project.clear();
    for (const QVariantMap &row : m_projectStore) {
        if (row.value(QStringLiteral("id")).toString() == previousId
            && !row.value(QStringLiteral("archived")).toBool()) {
            m_project = row;
            break;
        }
    }
    if (m_project.isEmpty()) {
        for (const QVariantMap &row : m_projectStore) {
            if (!row.value(QStringLiteral("archived")).toBool()) {
                m_project = row;
                break;
            }
        }
    }
    refreshProjectModel();
    if (m_project.value(QStringLiteral("id")).toString() != previousId) {
        loadWorkspace(m_project.value(QStringLiteral("id")).toString());
        emit selectedChapterChanged();
        emit selectedCharacterChanged();
        emit totalWordsChanged();
        emit chapterWordsChanged();
    }
    emit projectChanged();
}

void AppController::reloadVolumesFromRepository(const QString &projectId)
{
    if (!m_databaseMode || projectId != m_project.value(QStringLiteral("id")).toString())
        return;
    const QVariantMap response = m_projectController->volumes(projectId);
    if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
        emit toastRequested(response.value(QStringLiteral("message")).toString());
        return;
    }
    const QVariantList rows = response.value(QStringLiteral("data")).toList();
    bool matches = rows.size() == m_volumes.rowCount();
    if (matches) {
        for (int i = 0; i < rows.size(); ++i) {
            const QVariantMap stored = rows.at(i).toMap();
            const QVariantMap displayed = m_volumes.itemAt(i);
            if (stored.value(QStringLiteral("id")) != displayed.value(QStringLiteral("id"))
                || stored.value(QStringLiteral("title")) != displayed.value(QStringLiteral("title"))
                || stored.value(QStringLiteral("outline_text")).toString()
                       != displayed.value(QStringLiteral("body")).toString()) {
                matches = false;
                break;
            }
        }
    }
    if (matches) return;
    const QString selectedChapterId = m_selectedChapterId;
    loadWorkspace(projectId);
    setSelectedChapterId(selectedChapterId);
    emit projectChanged();
}

QVariantList AppController::archivedProjects() const
{
    QVariantList projects;
    for (const QVariantMap &project : m_projectStore) {
        if (!project.value("archived").toBool())
            continue;
        projects.append(record({{"id", project.value("id")},
                                {"title", project.value("title")},
                                {"subtitle", project.value("genre")}}));
    }
    return projects;
}

bool AppController::saveWorkspace()
{
    const QString id = m_project.value("id").toString();
    if (id.isEmpty()) return true;
    PerfTrace trace("saveWorkspace", id);
    if (m_wordCountTimer.isActive()) {
        m_wordCountTimer.stop();
        dispatchWordCount();
    }
    flushChapterBody();
    recordAutoVersion();
    trace.lap("flushAndVersion");
    if (m_databaseMode) return true;
    ProjectWorkspace &workspace = m_workspaces[id];
    workspace.chapters = m_chapters.items();
    workspace.volumes = m_volumes.items();
    workspace.characters = m_characters.items();
    workspace.npcs = m_npcs.items();
    workspace.relations = m_relations;
    workspace.items = m_items;
    workspace.lore = m_lore.items();
    workspace.versions = m_versionStore;
    workspace.selectedChapterId = m_selectedChapterId;
    workspace.selectedCharacterId = m_selectedCharacterId;
    workspace.totalWords = m_totalWords;
    workspace.chapterWordCounts = m_chapterWordCounts;
    workspace.collapsedVolumeIds = m_collapsedVolumeIds;
    workspace.chapterMoveHistory = m_chapterMoveHistory;
    trace.lap("copyWorkspace");
    return true;
}

void AppController::loadWorkspace(const QString &projectId)
{
    QVariantMap volumeResponse;
    if (m_databaseMode) {
        volumeResponse = m_projectController->volumes(projectId);
        if (volumeResponse.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
            emit toastRequested(volumeResponse.value(QStringLiteral("message")).toString());
            return;
        }
    }
    PerfTrace trace("loadWorkspace", projectId);
    m_loadingWorkspace = true;
    m_autoVersionTimer.stop();
    m_autoVersionChapterId.clear();
    ++m_outlineRevision;
    m_outlineTimer.stop();
    m_revealChapterId.clear();
    m_outlineRows.setItems({});
    resetVersionComparison();
    ProjectWorkspace workspace;
    if (m_databaseMode) {
        for (const QVariant &row : volumeResponse.value(QStringLiteral("data")).toList())
            workspace.volumes.append(uiVolume(row.toMap()));
        for (const QVariantMap &row : m_store.story().personas(projectId)) {
            QVariantMap person = uiPersona(row);
            const QString personId = row.value("id").toString();
            QVariantList capabilities;
            for (const QVariantMap &entry : m_store.story().capabilities(personId)) {
                QVariantMap item = entry;
                item.insert("initialUnlocked", entry.value("initial_unlocked").toBool());
                capabilities.append(item);
            }
            person.insert("capabilityCatalog", capabilities);
            if (row.value("profile_kind") == QLatin1String("npc")) workspace.npcs.append(person);
            else workspace.characters.append(person);
        }
        for (const QVariantMap &row : m_store.story().loreEntries(projectId))
            workspace.lore.append(uiLore(row));
        for (const QVariantMap &row : m_store.story().relations(projectId))
            workspace.relations.append(uiRelation(row));
        for (const QVariantMap &row : m_store.story().importantItems(projectId))
            workspace.items.append(uiItem(row));
        const auto chapterRows = m_store.writing().chapters(projectId);
        for (int index = 0; index < chapterRows.size(); ++index) {
            QVariantMap chapter = chapterRows.at(index);
            const QString chapterId = chapter.value("id").toString();
            const QString volumeId = chapter.value("volume_id").toString();
            QString volumeTitle;
            for (const QVariantMap &volume : workspace.volumes)
                if (volume.value("id") == volumeId) { volumeTitle = volume.value("title").toString(); break; }
            chapter.insert("volumeId", volumeId);
            chapter.insert("volume", volumeTitle);
            chapter.insert("subtitle", volumeTitle);
            chapter.insert("number", index + 1);
            chapter.insert("beats", chapter.value("beats_text"));
            chapter.insert("status", chapter.value("status_code"));
            chapter.insert("meta", QStringLiteral("%1 字").arg(countWords(chapter.value("body").toString())));
            QVariantList cast;
            for (const QVariantMap &link : m_store.writing().chapterCast(chapterId))
                cast.append(link.value("persona_id"));
            chapter.insert("castIds", cast);
            QVariantList scenes;
            for (QVariantMap scene : m_store.writing().scenes(chapterId)) {
                const QString sceneId = scene.value("id").toString();
                scene.insert("authorNotes", scene.value("author_notes"));
                QVariantList sceneCast;
                for (const QVariantMap &link : m_store.writing().sceneCast(sceneId))
                    sceneCast.append(link.value("persona_id"));
                scene.insert("castIds", sceneCast);
                QVariantList pov;
                for (const QVariantMap &link : m_store.writing().scenePovPersonas(sceneId))
                    pov.append(link.value("persona_id"));
                scene.insert("povPersonaIds", pov);
                QVariantList beats;
                for (QVariantMap beat : m_store.writing().beats(sceneId)) {
                    beat.insert("povPersonaId", beat.value("pov_persona_id"));
                    beats.append(beat);
                }
                scene.insert("beats", beats);
                QVariantList interactions;
                for (QVariantMap interaction : m_store.writing().interactions(sceneId)) {
                    QVariantList relationIds;
                    for (const QVariantMap &link : m_store.writing().interactionRelations(
                             interaction.value("id").toString()))
                        relationIds.append(link.value("relation_id"));
                    interaction.insert("relationIds", relationIds);
                    interactions.append(interaction);
                }
                scene.insert("interactions", interactions);
                scenes.append(scene);
            }
            chapter.insert("scenes", scenes);
            QVariantList proposals;
            for (QVariantMap proposal : m_store.timeline().proposals(chapterId)) {
                proposal.insert("sceneId", proposal.value("scene_id"));
                proposal.insert("beatId", proposal.value("beat_id"));
                proposal.insert("status", QStringLiteral("pending"));
                proposal.insert("effects", QJsonDocument::fromJson(
                    proposal.value("effects_json").toByteArray()).toVariant());
                proposals.append(proposal);
            }
            chapter.insert("changeProposals", proposals);
            QVariantList events;
            for (QVariantMap event : m_store.timeline().events(chapterId)) {
                event.insert("sceneId", event.value("scene_id"));
                event.insert("beatId", event.value("beat_id"));
                event.insert("order", event.value("event_order"));
                QVariantList effects;
                for (const QVariantMap &effect : m_store.timeline().effects(event.value("id").toString()))
                    effects.append(uiEffect(effect));
                event.insert("effects", effects);
                events.append(event);
            }
            chapter.insert("events", events);
            workspace.chapters.append(chapter);
            QVector<QVariantMap> versions;
            for (const QVariantMap &row : m_store.versions().versions(chapterId))
                versions.append(uiVersion(row));
            workspace.versions.insert(chapterId, versions);
        }
    } else {
        workspace = m_workspaces.value(projectId);
    }
    m_chapters.setItems(workspace.chapters);
    m_volumes.setItems(workspace.volumes);
    m_characters.setItems(workspace.characters);
    m_npcs.setItems(workspace.npcs);
    m_relations = workspace.relations;
    m_items = workspace.items;
    m_lore.setItems(workspace.lore);
    trace.lap("modelReset");
    m_versionStore = workspace.versions;
    m_totalWords = workspace.totalWords;
    m_chapterWordCounts = workspace.chapterWordCounts;
    if (m_databaseMode) {
        rebuildWordCounts();
        syncVolumeChapterCounts();
    }
    m_collapsedVolumeIds = workspace.collapsedVolumeIds;
    m_chapterMoveHistory = workspace.chapterMoveHistory;
    m_chapterVolumeFilter = QStringLiteral("所有卷");
    m_pendingBodyChapterId.clear();
    m_pendingBody.clear();
    m_selectedChapterId = workspace.selectedChapterId;
    m_selectedCharacterId = workspace.selectedCharacterId;
    m_settingLoreId = m_lore.rowCount() ? m_lore.itemAt(0).value("id").toString() : QString();
    m_outlineContextVolumeId = m_volumes.rowCount() ? m_volumes.itemAt(0).value("id").toString() : QString();
    if (m_chapters.indexOf(m_selectedChapterId) < 0)
        m_selectedChapterId = m_chapters.rowCount() ? m_chapters.itemAt(0).value("id").toString() : QString();
    if (m_characters.indexOf(m_selectedCharacterId) < 0)
        m_selectedCharacterId = m_characters.rowCount() ? m_characters.itemAt(0).value("id").toString() : QString();
    rebuildSelectedRelations();
    refreshVersionModel();
    rebuildOutlineRows();
    trace.lap("derivedModels");
    emit chapterStatsChanged();
    emit volumesChanged();
    emit chapterVolumeFilterChanged();
    emit chapterMoveAvailabilityChanged();
    emit loreCategoriesChanged();
    touchStory();
    trace.lap("notifications");
    m_loadingWorkspace = false;
}

void AppController::setProjectField(const QString &field,const QString &value)
{
    if (m_project.value(field).toString() == value) return;
    QVariantMap updated = m_project;
    updated.insert(field, value);
    if (field == QLatin1String("style")) updated.insert("writing_style", value);
    if (field == QLatin1String("rules")) updated.insert("ai_rules", value);
    if (field == QLatin1String("master")) updated.insert("master_outline", value);
    int index = 0;
    for (; index < m_projectStore.size(); ++index)
        if (m_projectStore.at(index).value("id") == m_project.value("id")) break;
    QString column = field;
    if (field == QLatin1String("style")) column = QStringLiteral("writing_style");
    if (field == QLatin1String("rules")) column = QStringLiteral("ai_rules");
    if (field == QLatin1String("master")) column = QStringLiteral("master_outline");
    if (m_databaseMode) {
        const QVariantMap current = m_projectController->project(m_project.value("id").toString());
        if (current.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
            emit toastRequested(current.value(QStringLiteral("message")).toString());
            return;
        }
        QVariantMap record = current.value(QStringLiteral("data")).toMap();
        record.insert(column, value);
        const QVariantMap response = m_projectController->updateProject(record);
        if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
            emit toastRequested(QStringLiteral("保存失败：")
                                + response.value(QStringLiteral("message")).toString());
            return;
        }
        updated = uiProject(response.value(QStringLiteral("data")).toMap());
    }
    m_project = updated;
    if (index < m_projectStore.size()) m_projectStore[index] = updated;
    if (field == "title" || field == "genre")
        m_projects.setItemValue(m_project.value("id").toString(), field == "genre" ? "subtitle" : "title", value);
    emit projectChanged();
}

void AppController::setMasterOutline(const QString &value) { setProjectField("master", value); }

void AppController::createProject()
{
    createProjectWithDetails({}, {});
}

void AppController::createProjectWithDetails(const QString &title, const QString &genre)
{
    discardCastDialog();
    discardReferenceDialog();
    if (!saveWorkspace()) return;
    const int n=m_projectStore.size()+1;
    QString id;
    QString volumeId;
    auto project=record({{"title",title.trimmed().isEmpty() ? QString("未命名作品 %1").arg(n) : title.trimmed()},{"genre",genre.trimmed()},{"theme",""},{"pov",""},{"style",""},{"synopsis",""},{"rules","AI 仅提供候选，不擅自改写设定。"},{"master",""}});
    ProjectWorkspace workspace;
    workspace.volumes.append(record({{"title","第一卷"},{"subtitle","0 个章节大纲 · 章节号全书连续"},{"body",""}}));
    if (m_databaseMode) {
        const QVariantMap fields{{"title", project.value("title")}, {"genre", project.value("genre")},
            {"theme", project.value("theme")}, {"pov", project.value("pov")},
            {"writing_style", project.value("style")}, {"synopsis", project.value("synopsis")},
            {"ai_rules", project.value("rules")}, {"master_outline", project.value("master")},
            {"sort_order", n - 1}};
        const QVariantMap response = m_projectController->createProjectWithFirstVolume(
            fields, {{"title", QStringLiteral("第一卷")}});
        if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
            emit toastRequested(QStringLiteral("创建项目失败：")
                                + response.value(QStringLiteral("message")).toString());
            return;
        }
        const QVariantMap created = response.value(QStringLiteral("data")).toMap();
        project = uiProject(created.value(QStringLiteral("project")).toMap());
        id = project.value(QStringLiteral("id")).toString();
        volumeId = created.value(QStringLiteral("volume")).toMap()
                       .value(QStringLiteral("id")).toString();
    } else {
        id = QUuid::createUuid().toString(QUuid::WithoutBraces);
        volumeId = QUuid::createUuid().toString(QUuid::WithoutBraces);
        m_workspaces.insert(id, workspace);
    }
    project.insert("id", id);
    workspace.volumes[0].insert("id", volumeId);
    if (!m_databaseMode) {
        m_workspaces.insert(id, workspace);
    }
    m_projectStore.append(project); m_project=project;
    refreshProjectModel();
    loadWorkspace(id);
    emit selectedChapterChanged(); emit selectedCharacterChanged();
    emit totalWordsChanged(); emit chapterWordsChanged();
    emit projectChanged(); emit toastRequested("已创建项目");
}

void AppController::selectProject(const QString &projectId)
{
    if (m_project.value("id").toString() == projectId) return;
    for(const auto &p:m_projectStore) if(p.value("id")==projectId
                                          && !p.value("archived").toBool()) {
        PerfTrace trace("selectProject", projectId);
        discardCastDialog();
        discardReferenceDialog();
        if (!saveWorkspace()) return;
        trace.lap("saveCurrent");
        m_project=p;
        loadWorkspace(projectId);
        trace.lap("loadTarget");
        emit selectedChapterChanged();
        emit selectedCharacterChanged();
        emit totalWordsChanged(); emit chapterWordsChanged();
        emit projectChanged(); emit toastRequested("已切换项目");
        trace.lap("notifications");
        return;
    }
}

void AppController::restoreProject(const QString &projectId)
{
    for (int i = 0; i < m_projectStore.size(); ++i) {
        QVariantMap &project = m_projectStore[i];
        if (project.value("id").toString() != projectId || !project.value("archived").toBool())
            continue;
        QVariantMap restored = project;
        restored.insert("archived", false);
        restored.insert("is_archive", 0);
        restored.insert("archived_at_ms", QVariant{});
        if (m_databaseMode) {
            const QVariantMap response = m_projectController->setProjectArchived(projectId, false);
            if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
                emit toastRequested(QStringLiteral("恢复项目失败：")
                                    + response.value(QStringLiteral("message")).toString());
                return;
            }
            restored = uiProject(response.value(QStringLiteral("data")).toMap());
        }
        project = restored;
        refreshProjectModel();
        emit projectChanged();
        emit toastRequested(QStringLiteral("项目已恢复"));
        return;
    }
}

QVariantMap AppController::selectedChapter() const { return m_chapters.itemAt(m_chapters.indexOf(m_selectedChapterId)); }
QVariantMap AppController::chapterById(const QString &id) const
{
    QVariantMap chapter = m_chapters.itemAt(m_chapters.indexOf(id));
    if (!chapter.isEmpty() && id == m_pendingBodyChapterId)
        chapter.insert("body", m_pendingBody);
    return chapter;
}
QVariantMap AppController::volumeById(const QString &id) const { return m_volumes.itemAt(m_volumes.indexOf(id)); }
void AppController::setSelectedChapterId(const QString &value)
{
    if (value == m_selectedChapterId || m_chapters.indexOf(value) < 0) return;
    if (m_wordCountTimer.isActive()) {
        m_wordCountTimer.stop();
        dispatchWordCount();
    }
    flushChapterBody();
    recordAutoVersion();
    m_selectedChapterId = value;
    refreshVersionModel();
    resetVersionComparison();
    emit selectedChapterChanged();
    emit chapterWordsChanged();
}
void AppController::setSelectedCharacterId(const QString &value)
{
    if (value == m_selectedCharacterId || m_characters.indexOf(value) < 0) return;
    m_selectedCharacterId = value;
    rebuildSelectedRelations();
    emit selectedCharacterChanged();
}

void AppController::updateChapterField(const QString &field,const QString &value)
{
    const int row=m_chapters.indexOf(m_selectedChapterId); if(row<0)return;
    if (m_chapters.itemAt(row).value(field).toString() == value) return;
    QString column = field;
    if (field == QLatin1String("status")) column = QStringLiteral("status_code");
    if (field == QLatin1String("beats")) column = QStringLiteral("beats_text");
    if (m_databaseMode && !m_store.writing().updateChapter(m_selectedChapterId,
                                                            {{column, value}})) {
        emit toastRequested(QStringLiteral("保存章节失败：") + m_store.error());
        return;
    }
    m_chapters.setItemValue(m_selectedChapterId, field, value);
    if (field == "title" || field == "summary")
        rebuildOutlineRows();
    if (field == "status") emit chapterStatsChanged();
    if (field == "title") touchStory();
    emit selectedChapterChanged();
}

QString AppController::chapterBody() const
{
    return m_selectedChapterId == m_pendingBodyChapterId
        ? m_pendingBody : selectedChapter().value("body").toString();
}
QString AppController::chapterTitle() const { return selectedChapter().value("title").toString(); }
QString AppController::chapterStatus() const { return selectedChapter().value("status").toString(); }
QVariantMap AppController::characterById(const QString &id) const { return m_characters.itemAt(m_characters.indexOf(id)); }
QVariantMap AppController::loreById(const QString &id) const { return m_lore.itemAt(m_lore.indexOf(id)); }
QString AppController::characterName() const { return m_characters.itemAt(m_characters.indexOf(m_selectedCharacterId)).value("title").toString(); }
QString AppController::characterBio() const { return m_characters.itemAt(m_characters.indexOf(m_selectedCharacterId)).value("body").toString(); }

void AppController::updateChapterBody(const QString &body)
{
    const int row=m_chapters.indexOf(m_selectedChapterId); if(row<0)return;
    if (chapterBody() == body) return;
    m_pendingBodyChapterId = m_selectedChapterId;
    m_pendingBody = body;
    const QString key = m_project.value("id").toString() + ':' + m_selectedChapterId;
    ++m_countRevisions[key];
    m_bodyCommitTimer.start();
    m_wordCountTimer.start();
    m_autoVersionChapterId = m_selectedChapterId;
    m_autoVersionTimer.start();
}

void AppController::flushChapterBody()
{
    m_bodyCommitTimer.stop();
    if (m_pendingBodyChapterId.isEmpty()) return;
    if (m_databaseMode && !m_store.writing().updateChapter(m_pendingBodyChapterId,
            {{QStringLiteral("body"), m_pendingBody}})) {
        emit toastRequested(QStringLiteral("保存正文失败：") + m_store.error());
        return;
    }
    m_chapters.setItemValue(m_pendingBodyChapterId, "body", m_pendingBody);
    m_pendingBodyChapterId.clear();
    m_pendingBody.clear();
    emit selectedChapterChanged();
}

void AppController::dispatchWordCount()
{
    if (m_selectedChapterId.isEmpty()) return;
    const QString projectId = m_project.value("id").toString();
    const QString chapterId = m_selectedChapterId;
    const QString key = projectId + ':' + chapterId;
    const quint64 revision = m_countRevisions.value(key);
    const QString body = chapterBody();
    auto *watcher = new QFutureWatcher<int>(this);
    connect(watcher, &QFutureWatcher<int>::finished, this,
            [this, watcher, projectId, chapterId, key, revision] {
        const int words = watcher->result();
        watcher->deleteLater();
        if (m_countRevisions.value(key) != revision) return;
        if (m_project.value("id").toString() == projectId) {
            const int previous = m_chapterWordCounts.value(chapterId);
            if (previous == words) return;
            m_totalWords += words - previous;
            m_chapterWordCounts.insert(chapterId, words);
            m_chapters.setItemValue(chapterId, "meta", QString("%1 字").arg(words));
            emit totalWordsChanged();
            if (chapterId == m_selectedChapterId) emit chapterWordsChanged();
        } else {
            ProjectWorkspace &workspace = m_workspaces[projectId];
            const int previous = workspace.chapterWordCounts.value(chapterId);
            workspace.totalWords += words - previous;
            workspace.chapterWordCounts.insert(chapterId, words);
            for (QVariantMap &chapter : workspace.chapters) {
                if (chapter.value("id").toString() == chapterId) {
                    chapter.insert("meta", QString("%1 字").arg(words));
                    break;
                }
            }
        }
    });
    watcher->setFuture(QtConcurrent::run([body] { return countWords(body); }));
}
void AppController::setChapterStatus(const QString &status) { updateChapterField("status",status); }
void AppController::createChapterWithDetails(const QString &volumeId, const QString &title, const QString &summary)
{
    const int volumeRow = m_volumes.indexOf(volumeId);
    const QVariantMap volume = m_volumes.itemAt(volumeRow >= 0 ? volumeRow : 0);
    if (volume.isEmpty()) {
        emit toastRequested("请先创建卷大纲");
        return;
    }
    const int number=m_chapters.rowCount()+1;
    const QString volumeTitle = volume.value("title").toString();
    const QString chapterTitle = title.trimmed().isEmpty() ? QString("新章节 %1").arg(number) : title.trimmed();
    QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    QString versionId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    if (m_databaseMode) {
        id = m_store.writing().createChapter(volume.value("id").toString(),
            {{"title", chapterTitle}, {"summary", summary.trimmed()},
             {"status_code", QStringLiteral("草稿")}, {"sort_order", number - 1}});
        if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建章节失败：") + m_store.error()); return; }
        versionId = m_store.versions().createVersion(id,
            {{"label", QStringLiteral("创建章节")}, {"kind", QStringLiteral("human")},
             {"body", QString()}, {"word_count", 0}});
        if (versionId.isEmpty()) {
            m_store.writing().deleteChapter(id);
            emit toastRequested(QStringLiteral("创建初始版本失败：") + m_store.error());
            return;
        }
    }
    const auto item=record({{"id",id},{"title",chapterTitle},{"subtitle",volumeTitle},{"body",""},{"status","草稿"},{"volume",volumeTitle},{"volumeId",volume.value("id")},{"number",number},{"meta","0 字"},{"summary",summary.trimmed()},{"beats",""},{"emotion",""},{"dialogue",""},{"focus",""},{"cast",""},{"castIds",QVariantList{}}});
    QVector<QVariantMap> chapters = m_chapters.items();
    chapters.append(item);
    renumberChapters(chapters);
    m_chapters.setItems(chapters);
    syncVolumeChapterCounts();
    emit chapterStatsChanged();
    rebuildOutlineRows();
    m_selectedChapterId=item.value("id").toString();
    m_chapterWordCounts.insert(m_selectedChapterId, 0);
    m_versionStore.insert(m_selectedChapterId, {record({{"id",versionId},{"title","创建章节"},{"subtitle",QDateTime::currentDateTime().toString("yyyy-MM-dd HH:mm")},{"body",""},{"wordCount",0},{"kind","human"}})});
    refreshVersionModel();emit selectedChapterChanged();emit chapterWordsChanged();emit projectChanged();emit toastRequested("已从大纲创建章节");
}
QString AppController::createVolume()
{
    return createVolumeWithTitle({});
}

QString AppController::createVolumeWithTitle(const QString &title)
{
    const QString name = title.trimmed().isEmpty() ? QString("第%1卷").arg(m_volumes.rowCount()+1) : title.trimmed();
    QString id;
    if (m_databaseMode) {
        const QVariantMap response = m_projectController->createVolume(
            {{"project_id", m_project.value("id")}, {"title", name},
             {"sort_order", m_volumes.rowCount()}});
        if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
            emit toastRequested(QStringLiteral("创建卷失败：")
                                + response.value(QStringLiteral("message")).toString());
            return {};
        }
        id = response.value(QStringLiteral("data")).toMap().value(QStringLiteral("id")).toString();
    } else {
        id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    }
    m_volumes.appendItem(record({{"id",id},{"title",name},{"subtitle","0 个章节大纲 · 章节号全书连续"},{"body",""}}));
    syncVolumeChapterCounts();
    rebuildOutlineRows();
    emit volumesChanged();
    emit projectChanged();
    emit toastRequested("已新增卷");
    return id;
}
void AppController::updateVolumeField(const QString &id,const QString &field,const QString &value)
{
    const int row = m_volumes.indexOf(id);
    if (row < 0) return;
    const QString oldTitle = m_volumes.itemAt(row).value("title").toString();
    if (m_volumes.itemAt(row).value(field).toString() == value) return;
    const QString column = field == QLatin1String("body") ? QStringLiteral("outline_text") : field;
    if (m_databaseMode) {
        const QVariantMap current = m_projectController->volume(id);
        if (current.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
            emit toastRequested(current.value(QStringLiteral("message")).toString());
            return;
        }
        QVariantMap record = current.value(QStringLiteral("data")).toMap();
        record.insert(column, value);
        const QVariantMap response = m_projectController->updateVolume(record);
        if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
            emit toastRequested(QStringLiteral("保存卷失败：")
                                + response.value(QStringLiteral("message")).toString());
            return;
        }
    }
    m_volumes.setItemValue(id,field,value);
    if (field == "title") {
        for (const QVariantMap &chapter : m_chapters.items()) {
            if (chapter.value("volumeId").toString() == id || chapter.value("volume").toString() == oldTitle) {
                const QString chapterId = chapter.value("id").toString();
                m_chapters.setItemValue(chapterId, "volume", value);
                m_chapters.setItemValue(chapterId, "subtitle", value);
                m_chapters.setItemValue(chapterId, "volumeId", id);
            }
        }
        if (m_chapterVolumeFilter == oldTitle) {
            m_chapterVolumeFilter = value;
            emit chapterVolumeFilterChanged();
        }
        rebuildOutlineRows();
        emit volumesChanged();
        emit selectedChapterChanged();
    }
    emit aiContextChanged();
}
QString AppController::createLoreWithDetails(const QVariantMap &values)
{
    const QString name = values.value("name").toString();
    const QString category = values.value("category").toString();
    const QString label = category.trimmed().isEmpty() ? QStringLiteral("世界观") : category.trimmed();
    const QString finalName = name.trimmed().isEmpty() ? QStringLiteral("新设定") : name.trimmed();
    const QString id = m_databaseMode
        ? m_store.story().createLoreEntry(m_project.value("id").toString(),
            {{"name", finalName}, {"category", label},
             {"initial_state", values.value("initialState").toString().trimmed()},
             {"description", values.value("description").toString().trimmed()},
             {"rule_text", values.value("rule").toString().trimmed()},
             {"limits_text", values.value("limits").toString().trimmed()},
             {"examples", values.value("examples").toString().trimmed()},
             {"author_notes", values.value("authorNotes").toString().trimmed()},
             {"icon", QStringLiteral("◇")}})
        : QUuid::createUuid().toString(QUuid::WithoutBraces);
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建设定失败：") + m_store.error()); return {}; }
    m_lore.appendItem(record({{"id",id},{"title",name.trimmed().isEmpty()?QStringLiteral("新设定"):name.trimmed()},{"subtitle",label},{"body",values.value("description").toString().trimmed()},{"icon","◇"},{"category",label},{"initialState",values.value("initialState").toString().trimmed()},{"rule",values.value("rule").toString().trimmed()},{"limits",values.value("limits").toString().trimmed()},{"examples",values.value("examples").toString().trimmed()},{"authorNotes",values.value("authorNotes").toString().trimmed()},{"connections",""}}));
    emit loreCategoriesChanged();
    emit projectChanged();
    touchStory();
    emit toastRequested("已新建设定");
    return id;
}

void AppController::createCharacterWithDetails(const QVariantMap &values)
{
    const QString name = values.value("name").toString();
    const QString role = values.value("role").toString();
    const QString label = role.trimmed().isEmpty() ? QStringLiteral("人物") : role.trimmed();
    const QString finalName = name.trimmed().isEmpty() ? QStringLiteral("新人物") : name.trimmed();
    QVariantMap fields{{"profile_kind", QStringLiteral("character")}, {"name", finalName},
                       {"role", label}, {"color", QStringLiteral("#588fca")},
                       {"initial_disguise", values.value("initialDisguise", false).toBool() ? 1 : 0}};
    for (const auto &pair : {qMakePair("identity", "identity_text"), qMakePair("tags", "tags_text"),
                             qMakePair("initialDisplayName", "initial_display_name"),
                             qMakePair("initialStage", "initial_stage"),
                             qMakePair("initialState", "initial_state"),
                             qMakePair("initialReaderKnowledge", "initial_reader_knowledge")})
        fields.insert(QLatin1String(pair.second), values.value(QLatin1String(pair.first)).toString().trimmed());
    for (const QString &field : {QStringLiteral("appearance"), QStringLiteral("physique"),
                                 QStringLiteral("personality"), QStringLiteral("background"),
                                 QStringLiteral("ability"), QStringLiteral("habits"),
                                 QStringLiteral("speech")})
        fields.insert(field, values.value(field).toString().trimmed());
    const QString id = m_databaseMode
        ? m_store.story().createPersonaWithCapabilities(m_project.value("id").toString(), fields, {})
        : QUuid::createUuid().toString(QUuid::WithoutBraces);
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建人物失败：") + m_store.error()); return; }
    QVariantMap character = record({{"id",id},{"title",name.trimmed().isEmpty()?QStringLiteral("新人物"):name.trimmed()},{"subtitle",label},{"body",""},{"role",label},{"color","#588fca"},{"capabilityCatalog",QVariantList{}}});
    for (const QString &field : {"identity", "tags", "appearance", "physique", "personality", "background", "ability", "habits", "speech", "initialDisplayName", "initialStage", "initialState", "initialReaderKnowledge"})
        character.insert(field, values.value(field).toString().trimmed());
    character.insert("initialDisguise", values.value("initialDisguise", false).toBool());
    m_characters.appendItem(character);
    m_selectedCharacterId = id;
    rebuildSelectedRelations();
    emit selectedCharacterChanged();
    emit projectChanged();
    touchStory();
    emit toastRequested("已新建人物卡");
}

void AppController::updateLoreField(const QString &id, const QString &field, const QString &value)
{
    if (m_lore.indexOf(id) < 0) return;
    QString column = field;
    if (field == QLatin1String("description")) column = QStringLiteral("description");
    if (field == QLatin1String("initialState")) column = QStringLiteral("initial_state");
    if (field == QLatin1String("rule")) column = QStringLiteral("rule_text");
    if (field == QLatin1String("limits")) column = QStringLiteral("limits_text");
    if (field == QLatin1String("authorNotes")) column = QStringLiteral("author_notes");
    if (field == QLatin1String("connections")) column = QStringLiteral("connections_text");
    if (m_databaseMode && !m_store.story().updateLoreEntry(id, {{column, value}})) {
        emit toastRequested(QStringLiteral("保存设定失败：") + m_store.error()); return;
    }
    const QString modelField = field == "name" ? "title" : field == "category" ? "subtitle" : field == "description" ? "body" : field;
    m_lore.setItemValue(id, modelField, value);
    if (field == "category") {
        m_lore.setItemValue(id, "category", value);
        emit loreCategoriesChanged();
    }
    touchStory();
    emit aiContextChanged();
}

void AppController::updateCharacterField(const QString &id, const QString &field, const QString &value)
{
    if (m_characters.indexOf(id) < 0) return;
    QString column = field;
    if (field == QLatin1String("description")) column = QStringLiteral("summary_text");
    if (field == QLatin1String("identity")) column = QStringLiteral("identity_text");
    if (field == QLatin1String("tags")) column = QStringLiteral("tags_text");
    if (field == QLatin1String("initialDisplayName")) column = QStringLiteral("initial_display_name");
    if (field == QLatin1String("initialStage")) column = QStringLiteral("initial_stage");
    if (field == QLatin1String("initialState")) column = QStringLiteral("initial_state");
    if (field == QLatin1String("initialReaderKnowledge")) column = QStringLiteral("initial_reader_knowledge");
    if (m_databaseMode && !m_store.story().updatePersona(id, {{column, value}})) {
        emit toastRequested(QStringLiteral("保存人物失败：") + m_store.error()); return;
    }
    const QString modelField = field == "name" ? "title" : field == "role" ? "subtitle" : field == "description" ? "body" : field;
    m_characters.setItemValue(id, modelField, value);
    if (field == "role") m_characters.setItemValue(id, "role", value);
    if (field == "name") syncCastSummaries();
    if (field == "name" || field == "role") rebuildSelectedRelations();
    if (id == m_selectedCharacterId && (field == "name" || field == "description" || field == "identity" || field == "tags"))
        emit selectedCharacterChanged();
    touchStory();
    emit aiContextChanged();
}

QVariantList AppController::relationTargets() const
{
    QVariantList targets;
    for (const QVariantMap &character : m_characters.items()) {
        if (character.value("id").toString() == m_selectedCharacterId) continue;
        targets.append(record({{"id", character.value("id")},
                               {"title", character.value("title")},
                               {"subtitle", character.value("role")}}));
    }
    return targets;
}

void AppController::rebuildSelectedRelations()
{
    QVector<QVariantMap> rows;
    for (const QVariantMap &relation : std::as_const(m_relations)) {
        const QString from = relation.value("from").toString();
        const QString to = relation.value("to").toString();
        if (from != m_selectedCharacterId && to != m_selectedCharacterId) continue;
        const QString targetId = from == m_selectedCharacterId ? to : from;
        const QVariantMap target = characterById(targetId);
        if (target.isEmpty()) continue;
        rows.append(record({{"id", relation.value("id")},
                            {"title", target.value("title")},
                            {"subtitle", target.value("role")},
                            {"body", relation.value("note")},
                            {"meta", relation.value("label")},
                            {"color", target.value("color")},
                            {"targetId", targetId}}));
    }
    m_selectedRelations.setItems(rows);
    emit selectedRelationsChanged();
}

void AppController::addRelation(const QString &targetId, const QString &label, const QString &note)
{
    createRelationType({{"from", m_selectedCharacterId}, {"fromType", "character"},
                        {"to", targetId}, {"toType", "character"},
                        {"label", label}, {"note", note}, {"direction", "both"},
                        {"initialActive", true}});
}

void AppController::updateRelationField(const QString &id, const QString &field, const QString &value)
{
    if (field != "label" && field != "note" && field != "direction") return;
    for (QVariantMap &relation : m_relations) {
        if (relation.value("id").toString() != id) continue;
        if (relation.value(field).toString() == value) return;
        if (m_databaseMode && !m_store.story().updateRelation(id, {{field, value}})) {
            emit toastRequested(QStringLiteral("保存关系失败：") + m_store.error()); return;
        }
        relation[field] = value;
        m_selectedRelations.setItemValue(id, field == "label" ? "meta" : "body", value);
        touchStory();
        return;
    }
}

void AppController::removeRelation(const QString &id)
{
    for (const QVariantMap &chapter : m_chapters.items()) {
        for (const QString &field : {"events", "changeProposals"})
            for (const QVariant &value : chapter.value(field).toList())
                for (const QVariant &effectValue : value.toMap().value("effects").toList())
                    if (effectValue.toMap().value("relationId").toString() == id) {
                        emit toastRequested(QStringLiteral("关系有事件或候选引用，请先处理历史"));
                        return;
                    }
        for (const QVariant &sceneValue : chapter.value("scenes").toList())
            for (const QVariant &interactionValue : sceneValue.toMap().value("interactions").toList())
                if (interactionValue.toMap().value("relationIds").toList().contains(id)) {
                    emit toastRequested(QStringLiteral("关系被场景互动引用，请先移除引用"));
                    return;
                }
    }
    for (int i = 0; i < m_relations.size(); ++i) {
        if (m_relations.at(i).value("id").toString() != id) continue;
        if (m_databaseMode && !m_store.story().deleteRelation(id)) {
            emit toastRequested(QStringLiteral("删除关系失败：") + m_store.error()); return;
        }
        m_relations.removeAt(i);
        rebuildSelectedRelations();
        touchStory();
        emit toastRequested(QStringLiteral("关系已移除"));
        return;
    }
}
void AppController::generateCandidate(const QString &instruction)
{
    if(instruction.trimmed().isEmpty()){emit toastRequested("先写下给当前对象的指令");return;}
    const QString target=m_module==ChapterModule?chapterTitle():m_module==SettingModule?characterName():projectTitle();
    m_candidate=QString("【本地模拟候选】\n\n围绕“%1”，建议先明确一个可验证的变化，再让人物的选择承担代价。\n\n这段结果只属于当前对象，可编辑、复制；正文对象才支持确认应用。\n\n对象：%2").arg(instruction.trimmed(),target);
    emit candidateChanged();
}
void AppController::clearCandidate(){m_candidate.clear();emit candidateChanged();}
void AppController::applyCandidate(const QString &text)
{
    if (m_candidate.isEmpty() || text.trimmed().isEmpty() || m_selectedChapterId.isEmpty())
        return;
    updateChapterBody(chapterBody() + QStringLiteral("\n\n") + text);
    emit selectedChapterChanged();
    emit toastRequested(QStringLiteral("候选已追加到正文末尾"));
    clearCandidate();
}

void AppController::appendVersion(const QString &chapterId, const QString &label,
                                  const QString &kind, const QString &body)
{
    const QString id = m_databaseMode
        ? m_store.versions().createVersion(chapterId,
            {{"label", label}, {"kind", kind}, {"body", body},
             {"word_count", countWords(body)}})
        : QUuid::createUuid().toString(QUuid::WithoutBraces);
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("保存版本失败：") + m_store.error()); return; }
    const QVariantMap version = record({
        {"id", id},
        {"title", label},
        {"subtitle", QDateTime::currentDateTime().toString("yyyy-MM-dd HH:mm")},
        {"createdAt", QDateTime::currentMSecsSinceEpoch()},
        {"body", body},
        {"wordCount", countWords(body)},
        {"kind", kind}
    });
    m_versionStore[chapterId].prepend(version);
    if (chapterId == m_selectedChapterId)
        refreshVersionModel();
    else
        emit versionsChanged();
}

void AppController::recordAutoVersion()
{
    m_autoVersionTimer.stop();
    const QString chapterId = std::exchange(m_autoVersionChapterId, {});
    if (chapterId.isEmpty() || m_chapters.indexOf(chapterId) < 0) return;
    const QString body = chapterById(chapterId).value("body").toString();
    QVector<QVariantMap> &versions = m_versionStore[chapterId];
    if (!versions.isEmpty() && versions.first().value("body").toString() == body)
        return;
    if (m_databaseMode) {
        appendVersion(chapterId, QStringLiteral("自动记录"), QStringLiteral("auto"), body);
        return;
    }

    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!versions.isEmpty() && versions.first().value("kind").toString() == "auto"
        && now - versions.first().value("createdAt").toLongLong() < 60000) {
        versions.first().insert("body", body);
        versions.first().insert("wordCount", countWords(body));
        versions.first().insert("subtitle", QDateTime::currentDateTime().toString("yyyy-MM-dd HH:mm"));
        if (chapterId == m_selectedChapterId) refreshVersionModel();
        else emit versionsChanged();
        return;
    }
    appendVersion(chapterId, QStringLiteral("自动记录"), QStringLiteral("auto"), body);
}

void AppController::addVersion(const QString &label)
{
    if (m_selectedChapterId.isEmpty()) return;
    m_autoVersionTimer.stop();
    m_autoVersionChapterId.clear();
    flushChapterBody();
    appendVersion(m_selectedChapterId,
                  label.trimmed().isEmpty() ? QStringLiteral("重要版本") : label.trimmed(),
                  QStringLiteral("milestone"), chapterBody());
    emit toastRequested("已保存重要版本");
}
void AppController::restoreVersion(const QString &versionId)
{
    const QVariantMap version = m_versions.itemAt(m_versions.indexOf(versionId));
    if (version.isEmpty()) return;
    m_autoVersionTimer.stop();
    m_autoVersionChapterId.clear();
    flushChapterBody();
    if (m_databaseMode) {
        if (!m_store.versions().restoreVersion(versionId)) {
            emit toastRequested(QStringLiteral("恢复版本失败：") + m_store.error()); return;
        }
        m_chapters.setItemValue(m_selectedChapterId, "body", version.value("body"));
        QVector<QVariantMap> rows;
        for (const QVariantMap &row : m_store.versions().versions(m_selectedChapterId))
            rows.append(uiVersion(row));
        m_versionStore.insert(m_selectedChapterId, rows);
        refreshVersionModel();
        emit selectedChapterChanged();
        emit toastRequested(QStringLiteral("已恢复所选版本"));
        return;
    }
    appendVersion(m_selectedChapterId, QStringLiteral("恢复前版本"),
                  QStringLiteral("human"), chapterBody());
    updateChapterBody(version.value("body").toString());
    m_autoVersionTimer.stop();
    m_autoVersionChapterId.clear();
    flushChapterBody();
    appendVersion(m_selectedChapterId, QStringLiteral("恢复：") + version.value("title").toString(),
                  QStringLiteral("human"), chapterBody());
    emit toastRequested("已恢复所选版本");
}
void AppController::refreshVersionModel()
{
    m_versions.setItems(m_versionStore.value(m_selectedChapterId));
    refreshVisibleVersions();
    if (!m_comparisonLeftId.isEmpty() || !m_comparisonRightId.isEmpty()) {
        ++m_comparisonRevision;
        m_comparisonBusy = false;
        m_comparisonReady = false;
        m_comparisonMessage = QStringLiteral("版本已更新，请重新查看差异。");
        m_versionDiffRows.setItems({});
        emit versionComparisonChanged();
    }
    emit versionsChanged();
}

void AppController::refreshVisibleVersions()
{
    QVector<QVariantMap> rows;
    for (const QVariantMap &version : m_versions.items()) {
        if (!m_importantVersionsOnly || version.value("kind").toString() == "milestone")
            rows.append(version);
    }
    m_visibleVersions.setItems(rows);
}

void AppController::setImportantVersionsOnly(bool value)
{
    if (m_importantVersionsOnly == value) return;
    m_importantVersionsOnly = value;
    refreshVisibleVersions();
    emit versionFilterChanged();
}

void AppController::resetVersionComparison()
{
    ++m_comparisonRevision;
    m_comparisonLeftId.clear();
    m_comparisonRightId.clear();
    m_comparisonMessage = QStringLiteral("选择两个版本，逐段查看变化。");
    m_comparisonReady = false;
    m_comparisonBusy = false;
    m_versionDiffRows.setItems({});
    emit versionComparisonChanged();
}

void AppController::selectVersionForComparison(const QString &versionId, bool left)
{
    if (!versionId.isEmpty() && m_versions.indexOf(versionId) < 0) return;
    QString &selected = left ? m_comparisonLeftId : m_comparisonRightId;
    if (selected == versionId) return;
    selected = versionId;
    ++m_comparisonRevision;
    m_comparisonReady = false;
    m_comparisonBusy = false;
    m_comparisonMessage = QStringLiteral("点击“查看差异”比较所选版本。");
    m_versionDiffRows.setItems({});
    emit versionComparisonChanged();
}

void AppController::compareSelectedVersions()
{
    const QVariantMap left = versionById(m_comparisonLeftId);
    const QVariantMap right = versionById(m_comparisonRightId);
    if (left.isEmpty() || right.isEmpty()) {
        m_comparisonMessage = QStringLiteral("请选择左侧和右侧两个版本。");
        m_comparisonReady = false;
        emit versionComparisonChanged();
        return;
    }
    const QString projectId = m_project.value("id").toString();
    const QString chapterId = m_selectedChapterId;
    const QString leftId = m_comparisonLeftId;
    const QString rightId = m_comparisonRightId;
    const quint64 revision = ++m_comparisonRevision;
    m_comparisonBusy = true;
    m_comparisonReady = false;
    m_comparisonMessage = QStringLiteral("正在比较段落…");
    m_versionDiffRows.setItems({});
    emit versionComparisonChanged();

    auto *watcher = new QFutureWatcher<QVector<QVariantMap>>(this);
    connect(watcher, &QFutureWatcher<QVector<QVariantMap>>::finished, this,
            [this, watcher, projectId, chapterId, leftId, rightId, revision] {
        const QVector<QVariantMap> rows = watcher->result();
        watcher->deleteLater();
        if (revision != m_comparisonRevision
            || projectId != m_project.value("id").toString()
            || chapterId != m_selectedChapterId
            || leftId != m_comparisonLeftId || rightId != m_comparisonRightId)
            return;
        int changes = 0;
        for (const QVariantMap &row : rows)
            changes += row.value("leftKind").toString() != "same";
        m_versionDiffRows.setItems(rows);
        m_comparisonBusy = false;
        m_comparisonReady = true;
        m_comparisonMessage = changes == 0 ? QStringLiteral("两个版本正文相同。")
                                          : QStringLiteral("比较完成：%1 处段落变化。").arg(changes);
        emit versionComparisonChanged();
    });
    watcher->setFuture(QtConcurrent::run([leftBody = left.value("body").toString(),
                                          rightBody = right.value("body").toString()] {
        return paragraphDiff(leftBody, rightBody);
    }));
}

void AppController::compareLatestVersions()
{
    if (m_versions.rowCount() < 2) {
        m_comparisonMessage = QStringLiteral("至少需要两个版本才能比较。");
        emit versionComparisonChanged();
        return;
    }
    m_comparisonLeftId = m_versions.itemAt(1).value("id").toString();
    m_comparisonRightId = m_versions.itemAt(0).value("id").toString();
    emit versionComparisonChanged();
    compareSelectedVersions();
}

void AppController::requestForm(const QString &kind, const QString &context)
{
    emit formRequested(kind, context);
}

void AppController::submitForm(const QString &kind, const QVariantMap &values, const QString &context)
{
    const auto value = [&values](const char *key) { return values.value(QLatin1String(key)).toString().trimmed(); };
    if (kind == "project") {
        createProjectWithDetails(value("title"), value("genre"));
        emit formCompleted(kind, m_project.value("id").toString());
    } else if (kind == "volume") {
        emit formCompleted(kind, createVolumeWithTitle(value("title")));
    } else if (kind == "chapter") {
        createChapterWithDetails(context, value("title"), value("summary"));
        emit formCompleted(kind, m_selectedChapterId);
    } else if (kind == "lore") {
        if (value("name").isEmpty()) { emit toastRequested(QStringLiteral("请先填写设定名称")); return; }
        emit formCompleted(kind, createLoreWithDetails(values));
    } else if (kind == "character") {
        if (value("name").isEmpty()) { emit toastRequested(QStringLiteral("请先填写人物真实姓名")); return; }
        createCharacterWithDetails(values);
        emit formCompleted(kind, m_selectedCharacterId);
    } else if (kind == "version") {
        addVersion(value("label"));
    } else if (kind == "rename-version") {
        if (m_versions.indexOf(context) < 0) return;
        const QString name = value("label");
        if (m_databaseMode && !name.isEmpty()
            && !m_store.versions().updateVersion(context, {{"label", name}})) {
            emit toastRequested(QStringLiteral("重命名版本失败：") + m_store.error()); return;
        }
        if (!name.isEmpty()) m_versions.setItemValue(context, "title", name);
        m_versions.setItemValue(context, "kind", "milestone");
        m_versionStore.insert(m_selectedChapterId, m_versions.items());
        refreshVisibleVersions();
        emit versionsChanged();
        emit versionComparisonChanged();
    } else if (kind == "tags") {
        if (!m_selectedCharacterId.isEmpty()) updateCharacterField(m_selectedCharacterId, "tags", value("tags"));
    }
}

void AppController::requestConfirm(const QString &kind, const QString &id)
{
    emit confirmRequested(kind, id);
}

void AppController::confirmAction(const QString &kind, const QString &id)
{
    if (kind == "move-beat") {
        const QStringList parts = id.split('|');
        if (parts.size() == 4)
            moveBeat(parts.at(0), parts.at(1), parts.at(2), parts.at(3).toInt());
        return;
    }
    if (kind == "archive-project") {
        if (activeProjectCount() <= 1) {
            emit toastRequested(QStringLiteral("至少保留一个未归档项目"));
            return;
        }
        const int row = std::find_if(m_projectStore.cbegin(), m_projectStore.cend(),
                                     [&id](const QVariantMap &project) {
            return project.value("id").toString() == id && !project.value("archived").toBool();
        }) - m_projectStore.cbegin();
        if (row >= m_projectStore.size())
            return;
        const bool current = m_project.value("id").toString() == id;
        if (current) {
            discardCastDialog();
            discardReferenceDialog();
            if (!saveWorkspace()) return;
        }
        QVariantMap archived = m_projectStore.at(row);
        archived.insert("archived", true);
        archived.insert("is_archive", 1);
        archived.insert("archived_at_ms", QDateTime::currentMSecsSinceEpoch());
        if (m_databaseMode) {
            const QVariantMap response = m_projectController->setProjectArchived(id, true);
            if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
                emit toastRequested(QStringLiteral("归档项目失败：")
                                    + response.value(QStringLiteral("message")).toString());
                return;
            }
            archived = uiProject(response.value(QStringLiteral("data")).toMap());
        }
        m_projectStore[row] = archived;
        refreshProjectModel();
        if (current) {
            for (const QVariantMap &project : m_projectStore) {
                if (project.value("archived").toBool())
                    continue;
                m_project = project;
                loadWorkspace(project.value("id").toString());
                break;
            }
            emit selectedChapterChanged();
            emit selectedCharacterChanged();
            emit totalWordsChanged();
            emit chapterWordsChanged();
        }
        emit projectChanged();
        emit toastRequested(QStringLiteral("项目已归档"));
    } else if (kind == "delete-project") {
        if (activeProjectCount() <= 1) {
            emit toastRequested(QStringLiteral("至少保留一个未归档项目"));
            return;
        }
        const int row = std::find_if(m_projectStore.cbegin(), m_projectStore.cend(),
                                     [&id](const QVariantMap &project) {
            return project.value("id").toString() == id && !project.value("archived").toBool();
        }) - m_projectStore.cbegin();
        if (row >= m_projectStore.size())
            return;
        const bool current = m_project.value("id").toString() == id;
        if (current) {
            discardCastDialog();
            discardReferenceDialog();
            if (!saveWorkspace()) return;
        }
        if (m_databaseMode) {
            const QVariantMap response = m_projectController->deleteProject(id);
            if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
                emit toastRequested(QStringLiteral("删除项目失败：")
                                    + response.value(QStringLiteral("message")).toString());
                return;
            }
        }
        m_projectStore.removeAt(row);
        m_workspaces.remove(id);
        if (current) {
            for (const QVariantMap &project : m_projectStore) {
                if (project.value("archived").toBool())
                    continue;
                m_project = project;
                loadWorkspace(project.value("id").toString());
                break;
            }
            emit selectedChapterChanged();
            emit selectedCharacterChanged();
            emit totalWordsChanged();
            emit chapterWordsChanged();
        }
        refreshProjectModel();
        emit projectChanged();
        emit toastRequested(QStringLiteral("项目已删除"));
    } else if (kind == "restore-version") {
        restoreVersion(id);
    } else if (kind == "remove-lore") {
        for (const QVariantMap &chapter : m_chapters.items()) {
            for (const QString &field : {"events", "changeProposals"})
                for (const QVariant &value : chapter.value(field).toList())
                    for (const QVariant &effect : value.toMap().value("effects").toList())
                        if (effect.toMap().value("loreId").toString() == id) {
                            emit toastRequested(QStringLiteral("设定已有事件或候选引用，不能直接移除"));
                            return;
                        }
        }
        for (const QVariantMap &relation : std::as_const(m_relations))
            if ((relation.value("fromType").toString() == QLatin1String("lore") && relation.value("from").toString() == id)
                || (relation.value("toType").toString() == QLatin1String("lore") && relation.value("to").toString() == id)) {
                emit toastRequested(QStringLiteral("设定仍被关系类型引用，不能直接移除"));
                return;
            }
        if (m_databaseMode && !m_store.story().deleteLoreEntry(id)) {
            emit toastRequested(QStringLiteral("删除设定失败：") + m_store.error()); return;
        }
        if (!m_lore.removeItem(id)) return;
        emit loreRemoved(id);
        emit loreCategoriesChanged();
        emit projectChanged();
        touchStory();
        emit toastRequested("设定已移除");
    } else if (kind == "remove-character") {
        for (const QVariantMap &chapter : m_chapters.items()) {
            for (const QString &field : {"events", "changeProposals"})
                for (const QVariant &value : chapter.value(field).toList())
                    for (const QVariant &effectValue : value.toMap().value("effects").toList()) {
                        const QVariantMap effect = effectValue.toMap();
                        if (effect.value("charId").toString() == id || effect.value("subjectId").toString() == id
                            || effect.value("observerId").toString() == id || effect.value("fromCharId").toString() == id
                            || effect.value("toCharId").toString() == id) {
                            emit toastRequested(QStringLiteral("人物已有事件或候选引用，请用故去事件记录结局"));
                            return;
                        }
                    }
        }
        for (const QVariantMap &relation : std::as_const(m_relations))
            if ((relation.value("fromType", QStringLiteral("character")).toString() == QLatin1String("character") && relation.value("from").toString() == id)
                || (relation.value("toType", QStringLiteral("character")).toString() == QLatin1String("character") && relation.value("to").toString() == id)) {
                emit toastRequested(QStringLiteral("人物仍被关系类型引用，请先处理关系"));
                return;
            }
        for (const QVariantMap &item : std::as_const(m_items))
            if (item.value("initialOwnerId").toString() == id) {
                emit toastRequested(QStringLiteral("人物仍有重要道具记录，不能直接移除"));
                return;
            }
        if (m_databaseMode && !m_store.story().deletePersona(id)) {
            emit toastRequested(QStringLiteral("删除人物失败：") + m_store.error()); return;
        }
        if (!m_characters.removeItem(id)) return;
        for (const QVariantMap &chapter : m_chapters.items()) {
            QVariantList castIds = chapter.value("castIds").toList();
            castIds.removeAll(id);
            m_chapters.setItemValue(chapter.value("id").toString(), "castIds", castIds);
        }
        syncCastSummaries();
        for (int i = m_relations.size() - 1; i >= 0; --i) {
            if (m_relations.at(i).value("from").toString() == id
                || m_relations.at(i).value("to").toString() == id)
                m_relations.removeAt(i);
        }
        if (m_selectedCharacterId == id)
            m_selectedCharacterId = m_characters.rowCount() ? m_characters.itemAt(0).value("id").toString() : QString();
        rebuildSelectedRelations();
        emit selectedCharacterChanged();
        emit selectedChapterChanged();
        emit projectChanged();
        touchStory();
        emit toastRequested("人物档案已移除");
    } else if (kind == "remove-volume") {
        if (m_volumes.rowCount() <= 1) {
            emit toastRequested("至少保留一卷");
            return;
        }
        const int row = m_volumes.indexOf(id);
        if (row < 0) return;
        const QString oldTitle = m_volumes.itemAt(row).value("title").toString();
        const QVariantMap replacement = m_volumes.itemAt(row == 0 ? 1 : 0);
        const QString replacementId = replacement.value("id").toString();
        const QString replacementTitle = replacement.value("title").toString();
        if (m_databaseMode) {
            const QVariantMap response = m_projectController->moveChaptersAndDeleteVolume(
                id, replacementId);
            if (response.value(QStringLiteral("code")).toInt() != static_cast<int>(ResponseCode::Ok)) {
                emit toastRequested(QStringLiteral("移除卷失败：")
                                    + response.value(QStringLiteral("message")).toString());
                return;
            }
        }
        for (const QVariantMap &chapter : m_chapters.items()) {
            if (chapter.value("volumeId").toString() == id || chapter.value("volume").toString() == oldTitle) {
                const QString chapterId = chapter.value("id").toString();
                m_chapters.setItemValue(chapterId, "volumeId", replacementId);
                m_chapters.setItemValue(chapterId, "volume", replacementTitle);
                m_chapters.setItemValue(chapterId, "subtitle", replacementTitle);
            }
        }
        m_volumes.removeItem(id);
        QVector<QVariantMap> chapters = m_chapters.items();
        renumberChapters(chapters);
        m_chapters.setItems(chapters);
        syncVolumeChapterCounts();
        m_chapterMoveHistory.clear();
        emit chapterMoveAvailabilityChanged();
        m_collapsedVolumeIds.remove(id);
        m_chapterVolumeFilter = QStringLiteral("所有卷");
        rebuildOutlineRows();
        emit volumeRemoved(id, replacementId);
        emit volumesChanged();
        emit chapterVolumeFilterChanged();
        emit projectChanged();
        emit selectedChapterChanged();
        emit readerChapterChanged();
        emit toastRequested("卷已移除，章节已移至其他卷");
    }
}

void AppController::requestReader(const QString &chapterId)
{
    if (m_chapters.indexOf(chapterId) < 0) {
        emit toastRequested("请先从大纲创建章节");
        return;
    }
    m_readerChapterId = chapterId;
    emit readerChapterChanged();
    emit readerRequested(chapterId);
}

QStringList AppController::volumeTitles() const
{
    QStringList titles{QStringLiteral("所有卷")};
    for (const QVariantMap &volume : m_volumes.items())
        titles.append(volume.value("title").toString());
    return titles;
}

int AppController::volumeChapterCount(const QString &volumeId) const
{
    int count = 0;
    for (const QVariantMap &chapter : m_chapters.items()) {
        if (chapter.value("volumeId").toString() == volumeId)
            ++count;
    }
    return count;
}

AppController::ChapterOrderSnapshot AppController::chapterOrderSnapshot() const
{
    ChapterOrderSnapshot snapshot;
    snapshot.reserve(m_chapters.rowCount());
    for (const QVariantMap &chapter : m_chapters.items())
        snapshot.append({chapter.value("id").toString(), chapter.value("volumeId").toString()});
    return snapshot;
}

void AppController::renumberChapters(QVector<QVariantMap> &chapters) const
{
    if (m_volumes.rowCount() == 0) return;
    QHash<QString, QVector<QVariantMap>> grouped;
    const QString fallbackId = m_volumes.itemAt(0).value("id").toString();
    for (QVariantMap chapter : std::as_const(chapters)) {
        QString volumeId = chapter.value("volumeId").toString();
        if (m_volumes.indexOf(volumeId) < 0) {
            for (const QVariantMap &volume : m_volumes.items()) {
                if (volume.value("title") == chapter.value("volume")) {
                    volumeId = volume.value("id").toString();
                    break;
                }
            }
        }
        if (m_volumes.indexOf(volumeId) < 0) volumeId = fallbackId;
        grouped[volumeId].append(std::move(chapter));
    }

    QVector<QVariantMap> ordered;
    ordered.reserve(chapters.size());
    for (const QVariantMap &volume : m_volumes.items()) {
        const QString volumeId = volume.value("id").toString();
        for (QVariantMap chapter : std::as_const(grouped[volumeId])) {
            chapter.insert("volumeId", volumeId);
            chapter.insert("volume", volume.value("title"));
            chapter.insert("subtitle", volume.value("title"));
            chapter.insert("number", ordered.size() + 1);
            ordered.append(std::move(chapter));
        }
    }
    chapters = std::move(ordered);
}

void AppController::syncVolumeChapterCounts()
{
    for (const QVariantMap &volume : m_volumes.items()) {
        const QString id = volume.value("id").toString();
        m_volumes.setItemValue(id, "subtitle",
                               QStringLiteral("%1 个章节大纲 · 章节号全书连续")
                                   .arg(volumeChapterCount(id)));
    }
}

bool AppController::moveChapter(const QString &chapterId, const QString &volumeId,
                                const QString &anchorChapterId, bool after)
{
    const int sourceIndex = m_chapters.indexOf(chapterId);
    const QVariantMap volume = volumeById(volumeId);
    if (sourceIndex < 0 || volume.isEmpty() || chapterId == anchorChapterId)
        return false;
    if (!anchorChapterId.isEmpty()) {
        const QVariantMap anchor = chapterById(anchorChapterId);
        if (anchor.isEmpty() || anchor.value("volumeId").toString() != volumeId)
            return false;
    }

    QVector<QVariantMap> reordered = m_chapters.items();
    QVariantMap chapter = reordered.takeAt(sourceIndex);
    chapter.insert("volumeId", volumeId);
    chapter.insert("volume", volume.value("title"));
    chapter.insert("subtitle", volume.value("title"));

    int insertIndex = reordered.size();
    if (!anchorChapterId.isEmpty()) {
        for (int index = 0; index < reordered.size(); ++index) {
            if (reordered.at(index).value("id").toString() == anchorChapterId) {
                insertIndex = index + (after ? 1 : 0);
                break;
            }
        }
    } else {
        const int targetVolumeIndex = m_volumes.indexOf(volumeId);
        for (int index = 0; index < reordered.size(); ++index) {
            const int rowVolumeIndex = m_volumes.indexOf(
                reordered.at(index).value("volumeId").toString());
            if (rowVolumeIndex > targetVolumeIndex) {
                insertIndex = index;
                break;
            }
        }
    }
    reordered.insert(insertIndex, std::move(chapter));
    renumberChapters(reordered);
    if (reordered == m_chapters.items()) return false;
    if (m_databaseMode) {
        QVector<QPair<QString, QString>> order;
        for (const QVariantMap &entry : reordered)
            order.append({entry.value("id").toString(), entry.value("volumeId").toString()});
        if (!m_store.writing().applyChapterOrder(m_project.value("id").toString(), order)) {
            emit toastRequested(QStringLiteral("移动章节失败：") + m_store.error()); return false;
        }
    }

    m_chapterMoveHistory.append(chapterOrderSnapshot());
    if (m_chapterMoveHistory.size() > 20) m_chapterMoveHistory.removeFirst();
    m_chapters.setItems(reordered);
    syncVolumeChapterCounts();
    rebuildOutlineRows();
    emit chapterMoveAvailabilityChanged();
    emit selectedChapterChanged();
    emit readerChapterChanged();
    touchStory();
    return true;
}

bool AppController::undoChapterMove()
{
    if (m_chapterMoveHistory.isEmpty()) return false;
    const ChapterOrderSnapshot snapshot = m_chapterMoveHistory.takeLast();
    const QVector<QVariantMap> current = m_chapters.items();
    QHash<QString, QVariantMap> byId;
    for (const QVariantMap &chapter : current)
        byId.insert(chapter.value("id").toString(), chapter);

    QVector<QVariantMap> restored;
    restored.reserve(current.size());
    for (const auto &[chapterId, volumeId] : snapshot) {
        if (!byId.contains(chapterId)) continue;
        QVariantMap chapter = byId.take(chapterId);
        if (m_volumes.indexOf(volumeId) >= 0) chapter.insert("volumeId", volumeId);
        restored.append(std::move(chapter));
    }
    for (const QVariantMap &chapter : current) {
        if (byId.contains(chapter.value("id").toString()))
            restored.append(chapter);
    }
    renumberChapters(restored);
    if (m_databaseMode) {
        QVector<QPair<QString, QString>> order;
        for (const QVariantMap &entry : restored)
            order.append({entry.value("id").toString(), entry.value("volumeId").toString()});
        if (!m_store.writing().applyChapterOrder(m_project.value("id").toString(), order)) {
            emit toastRequested(QStringLiteral("撤销移动失败：") + m_store.error()); return false;
        }
    }
    m_chapters.setItems(restored);
    syncVolumeChapterCounts();
    rebuildOutlineRows();
    emit chapterMoveAvailabilityChanged();
    emit selectedChapterChanged();
    emit readerChapterChanged();
    touchStory();
    return true;
}

int AppController::countChaptersWithStatus(const QString &status) const
{
    int count = 0;
    for (const QVariantMap &chapter : m_chapters.items()) {
        if (chapter.value("status").toString() == status) ++count;
    }
    return count;
}

int AppController::draftCount() const { return countChaptersWithStatus(QStringLiteral("草稿")); }
int AppController::reviewCount() const { return countChaptersWithStatus(QStringLiteral("待审阅")); }
int AppController::finalCount() const { return countChaptersWithStatus(QStringLiteral("已定稿")); }

int AppController::chapterVolumeFilterIndex() const
{
    const int index = volumeTitles().indexOf(m_chapterVolumeFilter);
    return index < 0 ? 0 : index;
}

void AppController::setChapterSearch(const QString &query)
{
    const QString normalized = query.trimmed();
    if (m_chapterSearch == normalized) return;
    m_chapterSearch = normalized;
    rebuildOutlineRows();
}

void AppController::setChapterVolumeFilter(const QString &volume)
{
    const QString next = volumeTitles().contains(volume) ? volume : QStringLiteral("所有卷");
    if (m_chapterVolumeFilter == next) return;
    m_chapterVolumeFilter = next;
    emit chapterVolumeFilterChanged();
    rebuildOutlineRows();
}

void AppController::toggleVolumeCollapsed(const QString &volumeId)
{
    if (m_volumes.indexOf(volumeId) < 0) return;
    if (m_collapsedVolumeIds.contains(volumeId))
        m_collapsedVolumeIds.remove(volumeId);
    else
        m_collapsedVolumeIds.insert(volumeId);
    rebuildOutlineRows();
}

int AppController::revealSelectedChapterInOutline()
{
    const QVariantMap chapter = selectedChapter();
    if (chapter.isEmpty()) return -1;
    const QString volumeId = chapter.value("volumeId").toString();
    const QString volumeTitle = chapter.value("volume").toString();
    if (m_chapterVolumeFilter != QStringLiteral("所有卷")
        && m_chapterVolumeFilter != volumeTitle) {
        m_chapterVolumeFilter = QStringLiteral("所有卷");
        emit chapterVolumeFilterChanged();
    }
    m_chapterSearch.clear();
    m_collapsedVolumeIds.remove(volumeId);
    if (m_chapters.rowCount() >= 128)
        m_revealChapterId = m_selectedChapterId;
    rebuildOutlineRows();
    return m_revealChapterId.isEmpty() ? m_outlineRows.indexOf(m_selectedChapterId) : -1;
}

void AppController::rebuildOutlineRows()
{
    ++m_outlineRevision;
    if (m_chapters.rowCount() >= 128) {
        m_outlineTimer.start();
        return;
    }
    m_outlineTimer.stop();
    m_outlineRows.setItems(buildOutlineRows(m_chapters.items(), m_volumes.items(),
                                             m_chapterSearch, m_chapterVolumeFilter,
                                             m_collapsedVolumeIds));
}

void AppController::dispatchOutlineBuild()
{
    const quint64 revision = m_outlineRevision;
    const QVector<QVariantMap> chapters = m_chapters.items();
    const QVector<QVariantMap> volumes = m_volumes.items();
    const QString search = m_chapterSearch;
    const QString volumeFilter = m_chapterVolumeFilter;
    const QSet<QString> collapsed = m_collapsedVolumeIds;
    auto *watcher = new QFutureWatcher<QVector<QVariantMap>>(this);
    connect(watcher, &QFutureWatcher<QVector<QVariantMap>>::finished, this,
            [this, watcher, revision] {
        const QVector<QVariantMap> rows = watcher->result();
        watcher->deleteLater();
        if (revision != m_outlineRevision) return;
        m_outlineRows.setItems(rows);
        if (!m_revealChapterId.isEmpty()) {
            const int row = m_outlineRows.indexOf(m_revealChapterId);
            m_revealChapterId.clear();
            emit outlineRevealReady(row);
        }
    });
    watcher->setFuture(QtConcurrent::run([chapters, volumes, search, volumeFilter, collapsed] {
        return buildOutlineRows(chapters, volumes, search, volumeFilter, collapsed);
    }));
}

QVariantMap AppController::loreCategoryCounts() const
{
    QVariantMap counts{{QStringLiteral("全部"), m_lore.rowCount()}};
    for (const QVariantMap &item : m_lore.items()) {
        const QString category = item.value("category").toString();
        counts.insert(category, counts.value(category).toInt() + 1);
    }
    return counts;
}

void AppController::stepReader(int direction)
{
    if (direction == 0) return;
    const int index = m_chapters.indexOf(m_readerChapterId);
    const QVariantMap next = m_chapters.itemAt(index + (direction > 0 ? 1 : -1));
    if (index < 0 || next.isEmpty()) {
        emit toastRequested(direction > 0 ? QStringLiteral("已经读到最后一章")
                                          : QStringLiteral("已经到达第一章"));
        return;
    }
    m_readerChapterId = next.value("id").toString();
    emit readerChapterChanged();
}

void AppController::continueWriting()
{
    setModule(m_chapters.rowCount() ? QStringLiteral("chapter") : QStringLiteral("outline"));
}

QVariantMap AppController::formDefinition(const QString &kind, const QString &context) const
{
    if (kind == "project")
        return record({{"heading", "新建项目"}, {"fields", QVariantList{
            fieldSpec("title", "书名", "例如：玻璃海岸"),
            fieldSpec("genre", "类型", "例如：奇幻悬疑")}}});
    if (kind == "volume")
        return record({{"heading", "新增卷"}, {"fields", QVariantList{
            fieldSpec("title", "卷名", "例如：第三卷 · 返航")}}});
    if (kind == "chapter")
        return record({{"heading", "新建章节大纲"}, {"fields", QVariantList{
            fieldSpec("title", "章节标题", "例如：舱门之外"),
            fieldSpec("summary", "章节内容 / 目标", "本章发生什么？", true)}}});
    if (kind == "lore")
        return record({{"heading", "新建初始世界设定"}, {"fields", QVariantList{
            fieldSpec("name", "名称", "设定、地点、规则或组织名称"),
            fieldSpec("category", "类别", "地点 / 规则 / 组织 / 技术"),
            fieldSpec("initialState", "起点状态", "故事开始时的情况"),
            fieldSpec("description", "核心概述", "故事起点的完整说明", true),
            fieldSpec("rule", "规则与适用条件", "生效范围与例外", true),
            fieldSpec("limits", "限制 / 代价", "约束和代价", true),
            fieldSpec("examples", "故事表现", "故事中的线索与呈现", true),
            fieldSpec("authorNotes", "作者备注", "仅供作者参考", true)}}});
    if (kind == "character")
        return record({{"heading", "新建初始人物卡"}, {"fields", QVariantList{
            fieldSpec("name", "真实姓名", "人物真实姓名"),
            fieldSpec("role", "角色类型", "主角、盟友、对手……"),
            fieldSpec("identity", "实际身份", "故事起点已确定的身份"),
            fieldSpec("tags", "人物标签", "用逗号分隔"),
            fieldSpec("initialDisplayName", "起点对外名字", "留空则使用真实姓名"),
            fieldSpec("initialStage", "起点阶段", "较长剧情时期"),
            fieldSpec("initialState", "起点此刻状态", "当下情况"),
            fieldSpec("initialReaderKnowledge", "起点读者认知", "读者目前知道什么"),
            fieldSpec("appearance", "外貌", {}, true),
            fieldSpec("physique", "体态", {}, true),
            fieldSpec("personality", "性格", {}, true),
            fieldSpec("habits", "习惯", {}, true),
            fieldSpec("speech", "语言", {}, true),
            fieldSpec("background", "背景", {}, true),
            fieldSpec("ability", "能力 / 特长", {}, true)}}});
    if (kind == "version")
        return record({{"heading", "标记重要版本"}, {"fields", QVariantList{
            fieldSpec("label", "版本名称", "例如：初稿完成 / 调整结尾后")}}});
    if (kind == "rename-version")
        return record({{"heading", "命名版本"}, {"fields", QVariantList{
            fieldSpec("label", "版本名称", {}, false,
                      versionById(context).value("title").toString())}}});
    if (kind == "tags")
        return record({{"heading", "编辑人物标签"}, {"fields", QVariantList{
            fieldSpec("tags", "用逗号分隔标签", "冷静、失忆、义肢", false,
                      characterById(m_selectedCharacterId).value("tags").toString())}}});
    return {};
}

QVariantMap AppController::confirmDefinition(const QString &kind, const QString &id) const
{
    QVariantMap project;
    for (const QVariantMap &candidate : m_projectStore) {
        if (candidate.value("id").toString() == id) {
            project = candidate;
            break;
        }
    }
    const QString projectTitle = project.value("title", QStringLiteral("当前项目")).toString();
    if (kind == "move-beat")
        return record({{"heading", "移动场景节拍"},
                       {"message", "该场景已有按节拍锚定的已确认事件。移动后，它们会随节拍一起移动并重算状态。"}});
    if (kind == "archive-project")
        return record({{"heading", "归档项目"},
                       {"message", QStringLiteral("“%1”将从当前项目列表移至已归档项目，可随时恢复。").arg(projectTitle)}});
    if (kind == "delete-project")
        return record({{"heading", "删除项目"},
                       {"message", QStringLiteral("“%1”及其章节、设定、人物和版本记录将被永久删除，无法恢复。").arg(projectTitle)}});
    if (kind == "remove-lore")
        return record({{"heading", "移除世界设定"},
                       {"message", QStringLiteral("确定移除「%1」？").arg(
                           loreById(id).value("title", QStringLiteral("这条设定")).toString())}});
    if (kind == "remove-character")
        return record({{"heading", "移除人物档案"},
                       {"message", QStringLiteral("确定移除「%1」？相关人物关系也会一并移除。").arg(
                           characterById(id).value("title", QStringLiteral("这名人物")).toString())}});
    if (kind == "remove-volume")
        return record({{"heading", "移除卷"},
                       {"message", QStringLiteral("将「%1」中的章节移至其他卷，不会删除正文。").arg(
                           volumeById(id).value("title", QStringLiteral("此卷")).toString())}});
    if (kind == "restore-version")
        return record({{"heading", "恢复到此版本"},
                       {"message", "当前正文会先保存为新版本，再恢复所选版本。"}});
    return {};
}

