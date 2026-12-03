#include "ControllerFactory.h"

#include "ProjectController.h"
#include "service/store/Store.h"

ControllerFactory::ControllerFactory(ApplicationRuntime &runtime, Store &store)
    : m_runtime(runtime), m_store(store)
{
}

ControllerFactory::~ControllerFactory() = default;

ProjectController &ControllerFactory::project()
{
    if (!m_project)
        m_project = std::make_unique<ProjectController>(m_store.projects(), m_runtime);
    return *m_project;
}
