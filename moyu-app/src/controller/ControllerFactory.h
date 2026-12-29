#pragma once

#include <memory>

#include "controller/private/GenericController.h"
#include "controller/private/IdeaController.h"
#include "controller/private/ProjectController.h"
#include "controller/private/ParamController.h"
#include "controller/private/StoryController.h"
#include "controller/private/TimelineController.h"
#include "controller/private/VersionController.h"
#include "controller/private/WritingController.h"
#include "controller/private/ChatController.h"
#include "service/store/runtime/RepositoryRuntime.h"

class ControllerFactory final
{
public:
    explicit ControllerFactory(ApplicationRuntime &runtime);
    ~ControllerFactory();

    ProjectController &project();
    IdeaController &idea();
    WritingController &writing();
    StoryController &story();
    TimelineController &timeline();
    VersionController &version();
    GenericController &generic();
    ParamController &params();
    ChatController &chat();

private:
    ApplicationRuntime &m_runtime;
    std::unique_ptr<RepositoryRuntime> m_repositoryRuntime;

    std::unique_ptr<ProjectController> m_project;
    std::unique_ptr<IdeaController> m_idea;
    std::unique_ptr<WritingController> m_writing;
    std::unique_ptr<StoryController> m_story;
    std::unique_ptr<TimelineController> m_timeline;
    std::unique_ptr<VersionController> m_version;
    std::unique_ptr<GenericRepository> m_repository;
    std::unique_ptr<GenericController> m_generic;
    std::unique_ptr<ParamController> m_params;
    std::unique_ptr<ChatController> m_chat;
};
