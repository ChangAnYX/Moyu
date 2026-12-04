#include "VersionController.h"

#include "service/store/VersionRepository.h"

VersionController::VersionController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

VersionController::~VersionController() = default;

VersionRepository &VersionController::repository()
{
    if (!m_repository) m_repository = std::make_unique<VersionRepository>();
    return *m_repository;
}

QVariantMap VersionController::versions(const QString &chapterId)
{ return readList(repository(), &VersionRepository::versions, chapterId); }

QVariantMap VersionController::version(const QString &versionId)
{ return readOne(repository(), &VersionRepository::version, versionId); }

QVariantMap VersionController::createVersion(const QVariantMap &fields)
{
    return createOne(repository(), &VersionRepository::createVersion, fields,
                     {"id", "project_id", "chapter_id", "label", "kind", "body"});
}

QVariantMap VersionController::updateVersion(const QVariantMap &record)
{
    return updateOne(repository(), &VersionRepository::version,
                     &VersionRepository::updateVersion, record);
}

QVariantMap VersionController::deleteVersion(const QString &versionId)
{
    return execute(repository(), &VersionRepository::deleteVersion,
                   &VersionRepository::version, versionId, versionId);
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
