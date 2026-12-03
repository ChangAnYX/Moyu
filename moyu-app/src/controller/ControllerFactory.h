#pragma once

#include <memory>

class ApplicationRuntime;
class ProjectController;
class Store;

class ControllerFactory final
{
public:
    ControllerFactory(ApplicationRuntime &runtime, Store &store);
    ~ControllerFactory();

    ProjectController &project();

private:
    ApplicationRuntime &m_runtime;
    Store &m_store;
    std::unique_ptr<ProjectController> m_project;
};
