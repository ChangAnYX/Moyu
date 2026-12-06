#pragma once

#include <memory>

class ApplicationRuntime;
class ProjectController;
class IdeaController;
class WritingController;
class StoryController;
class TimelineController;
class VersionController;
class GenericRepository;
class GenericController;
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

private:
    ApplicationRuntime &m_runtime;
    std::unique_ptr<ProjectController> m_project;
    std::unique_ptr<IdeaController> m_idea;
    std::unique_ptr<WritingController> m_writing;
    std::unique_ptr<StoryController> m_story;
    std::unique_ptr<TimelineController> m_timeline;
    std::unique_ptr<VersionController> m_version;

    std::unique_ptr<GenericRepository> m_repository;
    std::unique_ptr<GenericController> m_generic;
};
