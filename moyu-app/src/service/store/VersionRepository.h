#pragma once

#include "service/store/base/IRepository.h"

#include "../../../generated/chapter_version.hpp"

#include <QVector>
#include <optional>

class RepositoryRuntime;
class VersionController;

struct VersionComparison {
    QString left_id;
    QString right_id;
    QString left_body;
    QString right_body;
    bool same{};
    qint64 word_count_delta{};
};

class VersionRepository final : public IRepository
{
public:
    explicit VersionRepository(RepositoryRuntime &runtime);
    // 从当前章节正文创建快照，字数与时间字段由仓储生成。
    std::optional<moyu_generated::ChapterVersion> createSnapshot(
        const QString &chapter_id, const QString &label, const QString &kind);
    std::optional<moyu_generated::ChapterVersion> renameVersion(
        const QString &version_id, const QString &label);
    // 返回两个版本的正文、字数差和相同标记；不修改数据库。
    std::optional<VersionComparison> compareVersions(const QString &left_id, const QString &right_id);
    // 先保存恢复前正文，再把指定版本恢复到章节；全程一个事务。
    bool restoreVersion(const QString &version_id);

private:
    friend class VersionController;
    std::optional<moyu_generated::ChapterVersion> version(const QString &version_id);
    std::optional<moyu_generated::ChapterVersion> createVersion(moyu_generated::ChapterVersion value);
};
