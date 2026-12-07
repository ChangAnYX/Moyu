qt_add_executable(Moyu
    src/main.cpp
    src/application/themestore.h
    src/application/themestore.cpp
    src/domain/Response.h
    src/domain/StoryTimeline.h
    src/domain/StoryTimeline.cpp
    src/runtimer/ParamRuntime.h
    src/runtimer/ParamRuntime.cpp
    src/runtimer/LogRuntime.h
    src/runtimer/LogRuntime.cpp
    src/runtimer/ApplicationRuntime.h
    src/runtimer/ApplicationRuntime.cpp
    src/controller/ControllerFactory.h
    src/controller/ControllerFactory.cpp
    src/controller/IController.h
    src/controller/GenericController.h
    src/controller/GenericController.cpp
    src/controller/EntityRegistration.h
    src/controller/ProjectController.h
    src/controller/ProjectController.cpp
    src/controller/IdeaController.h
    src/controller/IdeaController.cpp
    src/controller/WritingController.h
    src/controller/WritingController.cpp
    src/controller/StoryController.h
    src/controller/StoryController.cpp
    src/controller/TimelineController.h
    src/controller/TimelineController.cpp
    src/controller/VersionController.h
    src/controller/VersionController.cpp
    src/ui/diagnostics/fpsmonitor.h
    src/ui/diagnostics/fpsmonitor.cpp
    # src/ui/diagnostics/perftrace.h
    # src/ui/models/listmodel.h
    # src/ui/models/listmodel.cpp
    # src/ui/models/filteredlistmodel.h
    # src/ui/models/filteredlistmodel.cpp
    src/ui/platform/windowframe.h
    src/ui/platform/windowframe.cpp
    src/service/store/conn/SqliteConnection.h
    src/service/store/conn/SqliteConnection.cpp
    src/service/store/ProjectRepository.h
    src/service/store/ProjectRepository.cpp
    src/service/store/WritingRepository.h
    src/service/store/WritingRepository.cpp
    src/service/store/StoryRepository.h
    src/service/store/StoryRepository.cpp
    src/service/store/TimelineRepository.h
    src/service/store/TimelineRepository.cpp
    src/service/store/VersionRepository.h
    src/service/store/VersionRepository.cpp
    src/service/store/IdeaRepository.h
    src/service/store/IdeaRepository.cpp
    src/service/store/GenericRepository.h
    src/service/store/GenericRepository.cpp
)
target_include_directories(Moyu PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/application"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/ui/diagnostics"
)

file(GLOB_RECURSE MOYU_QML_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/*.qml"
)
foreach(qml_file IN LISTS MOYU_QML_FILES)
    file(RELATIVE_PATH qml_alias "${CMAKE_CURRENT_SOURCE_DIR}/qml" "${qml_file}")
    set_source_files_properties("${qml_file}" PROPERTIES QT_RESOURCE_ALIAS "${qml_alias}")
endforeach()
set_source_files_properties(qml/api/Utils.js PROPERTIES QT_RESOURCE_ALIAS "api/Utils.js")
set_source_files_properties(qml/pages/dialogs/FormSpecs.js PROPERTIES QT_RESOURCE_ALIAS "pages/dialogs/FormSpecs.js")
set_source_files_properties(qml/presentation/WorkspaceProjection.js PROPERTIES QT_RESOURCE_ALIAS "presentation/WorkspaceProjection.js")
set_source_files_properties(qml/presentation/WritingProjection.js PROPERTIES QT_RESOURCE_ALIAS "presentation/WritingProjection.js")
set_source_files_properties(qml/presentation/StoryLists.js PROPERTIES QT_RESOURCE_ALIAS "presentation/StoryLists.js")
set_source_files_properties(qml/pages/review/VersionProjection.js PROPERTIES QT_RESOURCE_ALIAS "pages/review/VersionProjection.js")
set_source_files_properties(qml/AppTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(qml/UiState.qml qml/UiCommands.qml qml/app/DataChanges.qml
    qml/api/EntityAPI.qml qml/api/IdeaAPI.qml qml/api/ProjectAPI.qml
    qml/api/WritingAPI.qml qml/api/StoryAPI.qml qml/api/TimelineAPI.qml
    qml/api/VersionAPI.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(Moyu
    URI MoyuApp
    VERSION 1.0
    IMPORTS DesignKit
    QML_FILES ${MOYU_QML_FILES}
    qml/components/ArchiveDelButton.qml
    qml/api/Utils.js
    qml/pages/dialogs/FormSpecs.js
    qml/presentation/WorkspaceProjection.js
    qml/presentation/WritingProjection.js
    qml/presentation/StoryLists.js
    qml/pages/review/VersionProjection.js
    SOURCES src/controller/ThemeController.h src/controller/ThemeController.cpp
    src/controller/ChatController.h src/controller/ChatController.cpp
    src/controller/IController.cpp
)

# qt_add_resources(MOYU_RESOURCE_SOURCES resources/resources.qrc)
# target_sources(Moyu PRIVATE ${MOYU_RESOURCE_SOURCES})

set_target_properties(Moyu PROPERTIES
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
)
target_link_libraries(Moyu PRIVATE
    Qt6::Quick Qt6::QuickControls2 Qt6::Qml Qt6::Concurrent Qt6::Sql QWindowKit::Quick DesignKit DesignKitplugin
)

qt_add_resources(Moyu "moyu_sql_schema"
    PREFIX "/"
    FILES res/sql/001-schema.sql
)

include(CheckIPOSupported)
check_ipo_supported(RESULT MOYU_IPO_SUPPORTED OUTPUT MOYU_IPO_ERROR)
if(MOYU_IPO_SUPPORTED)
    set_property(TARGET Moyu PROPERTY INTERPROCEDURAL_OPTIMIZATION_RELEASE TRUE)
else()
    message(STATUS "Release IPO unavailable: ${MOYU_IPO_ERROR}")
endif()
target_precompile_headers(Moyu PRIVATE
    "$<$<CONFIG:Release>:${CMAKE_CURRENT_SOURCE_DIR}/src/pch.h>"
)
if(MSVC)
    target_compile_options(Moyu PRIVATE
        "$<$<CONFIG:Release>:/Gy>"
        "$<$<CONFIG:Release>:/Gw>"
    )
    target_link_options(Moyu PRIVATE
        "$<$<CONFIG:Release>:/OPT:REF>"
        "$<$<CONFIG:Release>:/OPT:ICF>"
    )
endif()


if(WIN32)
    find_program(WINDEPLOYQT_EXECUTABLE NAMES windeployqt
        HINTS "${Qt6_DIR}/../../../bin"
        REQUIRED
    )
    add_custom_target(deployMoyu
        COMMAND "${WINDEPLOYQT_EXECUTABLE}"
            --no-translations
            --qmldir "${CMAKE_CURRENT_SOURCE_DIR}/qml"
            "$<TARGET_FILE:Moyu>"
        DEPENDS Moyu
        VERBATIM
    )
endif()

install(TARGETS Moyu BUNDLE DESTINATION . RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR})
