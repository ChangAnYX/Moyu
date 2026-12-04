#include "ControllerFactory.h"

#include "ProjectController.h"
#include "IdeaController.h"
#include "WritingController.h"
#include "StoryController.h"
#include "TimelineController.h"
#include "VersionController.h"

ControllerFactory::ControllerFactory(ApplicationRuntime &runtime)
    : m_runtime(runtime)
{
}

ControllerFactory::~ControllerFactory() = default;

ProjectController &ControllerFactory::project()
{
    if (!m_project)
        m_project = std::make_unique<ProjectController>(m_runtime);
    return *m_project;
}

IdeaController &ControllerFactory::idea()
{
    if (!m_idea) m_idea = std::make_unique<IdeaController>(m_runtime);
    return *m_idea;
}

WritingController &ControllerFactory::writing()
{
    if (!m_writing) m_writing = std::make_unique<WritingController>(m_runtime);
    return *m_writing;
}

StoryController &ControllerFactory::story()
{
    if (!m_story) m_story = std::make_unique<StoryController>(m_runtime);
    return *m_story;
}

TimelineController &ControllerFactory::timeline()
{
    if (!m_timeline) m_timeline = std::make_unique<TimelineController>(m_runtime);
    return *m_timeline;
}

VersionController &ControllerFactory::version()
{
    if (!m_version) m_version = std::make_unique<VersionController>(m_runtime);
    return *m_version;
}
