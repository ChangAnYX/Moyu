#pragma once

#include "IdeaRepository.h"
#include "ProjectRepository.h"
#include "StoryRepository.h"
#include "TimelineRepository.h"
#include "VersionRepository.h"
#include "WritingRepository.h"

#include <memory>

class SqliteConnection;

class Store final
{
public:
    Store();
    ~Store();
    Store(const Store &) = delete;
    Store &operator=(const Store &) = delete;

    bool open(const QString &path = {});
    QString error() const;
    ProjectRepository &projects() { return m_projects; }
    WritingRepository &writing() { return m_writing; }
    StoryRepository &story() { return m_story; }
    TimelineRepository &timeline() { return m_timeline; }
    VersionRepository &versions() { return m_versions; }
    IdeaRepository &ideas() { return m_ideas; }

private:
    std::unique_ptr<SqliteConnection> m_connection;
    ProjectRepository m_projects;
    WritingRepository m_writing;
    StoryRepository m_story;
    TimelineRepository m_timeline;
    VersionRepository m_versions;
    IdeaRepository m_ideas;
};
