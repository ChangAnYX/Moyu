qt_add_executable(generic_repository_tests
    generic_repository_tests.cpp
    ../src/service/store/GenericRepository.cpp
    ../src/service/store/IdeaRepository.cpp
    ../src/service/store/ProjectRepository.cpp
    ../src/service/store/WritingRepository.cpp
    ../src/service/store/TimelineRepository.cpp
    ../src/service/store/VersionRepository.cpp
    ../src/service/store/conn/SqliteConnection.cpp
    ../src/service/store/base/IRepository.cpp
    ../src/service/store/runtime/RepositoryRuntime.cpp
    ../src/runtime/ApplicationRuntime.cpp
    ../src/runtime/ParamRuntime.cpp
    ../src/runtime/LogRuntime.cpp
)
target_include_directories(generic_repository_tests PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../src"
    "${CMAKE_CURRENT_SOURCE_DIR}/../src/controller"
)
target_link_libraries(generic_repository_tests PRIVATE Qt6::Core Qt6::Sql)

set(schema_file "${CMAKE_CURRENT_SOURCE_DIR}/../res/sql/001-schema.sql")
set_source_files_properties("${schema_file}" PROPERTIES
    QT_RESOURCE_ALIAS "res/sql/001-schema.sql")
qt_add_resources(generic_repository_tests "generic_repository_schema"
    PREFIX "/"
    FILES "${schema_file}"
)

add_test(NAME generic_repository COMMAND generic_repository_tests)

qt_add_executable(api_utils_tests
    api_utils_tests.cpp
    ../src/domain/StoryTimeline.h
    ../src/domain/StoryTimeline.cpp
)
target_include_directories(api_utils_tests PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/../src")
target_link_libraries(api_utils_tests PRIVATE Qt6::Core Qt6::Qml)
target_compile_definitions(api_utils_tests PRIVATE
    WORKSPACE_PROJECTION_FILE="${CMAKE_CURRENT_SOURCE_DIR}/../qml/presentation/WorkspaceProjection.js")
set(utils_file "${CMAKE_CURRENT_SOURCE_DIR}/../qml/api/Utils.js")
set_source_files_properties("${utils_file}" PROPERTIES QT_RESOURCE_ALIAS "api/Utils.js")
qt_add_resources(api_utils_tests "api_utils_resources"
    PREFIX "/"
    FILES "${utils_file}"
)
add_test(NAME api_utils COMMAND api_utils_tests)

qt_add_executable(entity_api_tests entity_api_tests.cpp)
target_link_libraries(entity_api_tests PRIVATE Qt6::Core Qt6::Qml)
target_compile_definitions(entity_api_tests PRIVATE
    ENTITY_API_FILE="${CMAKE_CURRENT_SOURCE_DIR}/../qml/api/EntityAPI.qml"
    DATA_CHANGES_FILE="${CMAKE_CURRENT_SOURCE_DIR}/../qml/app/DataChanges.qml")
add_test(NAME entity_api COMMAND entity_api_tests)

qt_add_executable(ui_commands_tests ui_commands_tests.cpp)
target_link_libraries(ui_commands_tests PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)
target_compile_definitions(ui_commands_tests PRIVATE
    UI_COMMANDS_FILE="${CMAKE_CURRENT_SOURCE_DIR}/../qml/UiCommands.qml")
add_test(NAME ui_commands COMMAND ui_commands_tests)
set_tests_properties(ui_commands PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

qt_add_executable(param_runtime_tests
    param_runtime_tests.cpp
    ../src/runtime/ParamRuntime.h
    ../src/runtime/ParamRuntime.cpp
)
target_include_directories(param_runtime_tests PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/../src")
target_link_libraries(param_runtime_tests PRIVATE Qt6::Core)
add_test(NAME param_runtime COMMAND param_runtime_tests)
