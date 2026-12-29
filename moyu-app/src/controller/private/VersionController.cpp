#include "VersionController.h"

#include "controller/base/EntityRegistration.h"
#include "service/store/VersionRepository.h"

void VersionController::registerEntity(GenericRepository &repo)
{
    EntityConfigBuilder("chapter_versions", "chapter_id")
        .fields({"id", "project_id", "chapter_id", "kind", "body", "word_count",
                 "created_at_ms", "updated_at_ms"}, false, false, true)
        .fields({"label"}, false, false, true)
        .label("label", tr("版本名称"))
        .sortFields({"id", "created_at_ms"})
        .registerAs(repo, "chapter_versions");
}

VersionController::VersionController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

VersionController::~VersionController() = default;

VersionRepository &VersionController::repository()
{
    if (!m_repository) m_repository = std::make_unique<VersionRepository>(repositoryRuntime());
    return *m_repository;
}






QVariantMap VersionController::createSnapshot(const QString &chapterId, const QString &label,
                                              const QString &kind)
{
    try {
        const auto created = repository().createSnapshot(chapterId, label, kind);
        if (!created)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid chapter or version kind"));
        emit changed();
        return reply(ResponseCode::Ok, created->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap VersionController::renameVersion(const QString &versionId, const QString &label)
{
    try {
        if (!repository().version(versionId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Version not found"));
        const auto updated = repository().renameVersion(versionId, label);
        if (!updated)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid version label"));
        emit changed();
        return reply(ResponseCode::Ok, updated->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap VersionController::compareVersions(const QString &leftId, const QString &rightId)
{
    try {
        const auto result = repository().compareVersions(leftId, rightId);
        if (!result)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Versions must share a chapter"));
        return reply(ResponseCode::Ok, QVariantMap{
            {QStringLiteral("left_id"), result->left_id},
            {QStringLiteral("right_id"), result->right_id},
            {QStringLiteral("left_body"), result->left_body},
            {QStringLiteral("right_body"), result->right_body},
            {QStringLiteral("same"), result->same},
            {QStringLiteral("word_count_delta"), result->word_count_delta}});
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap VersionController::restoreVersion(const QString &versionId)
{
    return execute(repository(), &VersionRepository::restoreVersion,
                   &VersionRepository::version, versionId, versionId);
}
