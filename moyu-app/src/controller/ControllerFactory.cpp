#include "ControllerFactory.h"

#include "controller/private/ProjectController.h"
#include "controller/private/IdeaController.h"
#include "controller/private/WritingController.h"
#include "controller/private/StoryController.h"
#include "controller/private/TimelineController.h"
#include "controller/private/VersionController.h"
#include "controller/private/GenericController.h"
#include "controller/private/ParamController.h"
#include "service/store/GenericRepository.h"

ControllerFactory::ControllerFactory(ApplicationRuntime &runtime)
    : m_runtime(runtime)
{
    m_repositoryRuntime = std::make_unique<RepositoryRuntime>(m_runtime);
    m_repository = std::make_unique<GenericRepository>(*m_repositoryRuntime);
    ProjectController::registerEntity(*m_repository);
    IdeaController::registerEntity(*m_repository);
    WritingController::registerEntity(*m_repository);
    StoryController::registerEntity(*m_repository);
    TimelineController::registerEntity(*m_repository);
    VersionController::registerEntity(*m_repository);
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

GenericController &ControllerFactory::generic()
{
    if (!m_generic)
        m_generic = std::make_unique<GenericController>(m_runtime, *m_repository);
    return *m_generic;
}

ParamController &ControllerFactory::params()
{
    if (!m_params) m_params = std::make_unique<ParamController>(m_runtime);
    return *m_params;
}

ChatController &ControllerFactory::chat()
{
    if (!m_chat) m_chat = std::make_unique<ChatController>(m_runtime);
    return *m_chat;
}
