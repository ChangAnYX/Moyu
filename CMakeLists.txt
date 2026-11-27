cmake_minimum_required(VERSION 3.21)

project(Moyu VERSION 0.1 LANGUAGES CXX)

if(MSVC AND CMAKE_GENERATOR MATCHES "Ninja")
    # CMake 4.1 RC can store a mojibake prefix on Chinese Windows, so Ninja
    # silently misses header dependencies. Match the compiler's actual output.
    if(CMAKE_CXX_CL_SHOWINCLUDES_PREFIX MATCHES "娉ㄦ剰")
        set(CMAKE_CL_SHOWINCLUDES_PREFIX "注意: 包含文件:  ")
    endif()
endif()

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(QT_QML_GENERATE_QMLLS_INI ON)

find_package(Qt6 6.10 REQUIRED COMPONENTS Quick Qml Concurrent)
qt_standard_project_setup(REQUIRES 6.10)

# QWindowKit is vendored with the project. Link it statically so the
# frameless-window integration does not add another runtime DLL to deploy.
set(QWINDOWKIT_BUILD_STATIC ON CACHE BOOL "Build QWindowKit statically" FORCE)
set(QWINDOWKIT_BUILD_WIDGETS OFF CACHE BOOL "Build QWindowKit Widgets module" FORCE)
set(QWINDOWKIT_BUILD_QUICK ON CACHE BOOL "Build QWindowKit Quick module" FORCE)
set(QWINDOWKIT_BUILD_EXAMPLES OFF CACHE BOOL "Build QWindowKit examples" FORCE)
set(QWINDOWKIT_BUILD_TESTS OFF CACHE BOOL "Build QWindowKit tests" FORCE)
set(QWINDOWKIT_INSTALL OFF CACHE BOOL "Install QWindowKit" FORCE)
add_subdirectory(3rdparty/qwindowkit EXCLUDE_FROM_ALL)

qt_add_executable(Moyu
    main.cpp
    app/appcontroller.h
    app/appcontroller.cpp
    app/appcontroller_dialogs.cpp
    app/workspacecommands.h
    app/workspacecommands.cpp
    app/storytimeline.h
    app/storytimeline.cpp
    app/storyworkspace.cpp
    ui/diagnostics/fpsmonitor.h
    ui/diagnostics/fpsmonitor.cpp
    ui/models/listmodel.h
    ui/models/listmodel.cpp
    ui/models/filteredlistmodel.h
    ui/models/filteredlistmodel.cpp
    ui/platform/windowframe.h
    ui/platform/windowframe.cpp
)
target_include_directories(Moyu PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/app"
    "${CMAKE_CURRENT_SOURCE_DIR}/ui/diagnostics"
)

qt_add_library(MoyuDesign STATIC)
set(MOYU_DESIGN_QML_FILES
    ui/design/Appearance.qml
    ui/design/controls/QButton.qml
    ui/design/controls/QPanel.qml
    ui/design/controls/QField.qml
    ui/design/controls/QTextField.qml
    ui/design/controls/QTextArea.qml
    ui/design/controls/QScrollBar.qml
    ui/design/controls/QScrollView.qml
    ui/design/controls/QPopup.qml
    ui/design/controls/QMenu.qml
    ui/design/controls/QMenuItem.qml
    ui/design/controls/QMenuSeparator.qml
    ui/design/controls/QComboBox.qml
    ui/design/controls/QCheckBox.qml
    ui/design/controls/QToolTip.qml
)
foreach(qml_file IN LISTS MOYU_DESIGN_QML_FILES)
    string(REGEX REPLACE "^ui/design/(controls/)?" "" qml_alias "${qml_file}")
    set_source_files_properties("${qml_file}" PROPERTIES QT_RESOURCE_ALIAS "${qml_alias}")
endforeach()
set_source_files_properties(ui/design/Appearance.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
qt_add_qml_module(MoyuDesign
    URI Moyu.Design
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/Moyu/Design"
    QML_FILES ${MOYU_DESIGN_QML_FILES}
)
target_link_libraries(MoyuDesign PRIVATE Qt6::Quick Qt6::Qml)

set(MOYU_QML_FILES
    ui/Main.qml
    ui/shell/AppLayout.qml
    ui/shell/TitleBar.qml
    ui/components/TitleBarButton.qml
    ui/components/TitleBarMenuButton.qml
    ui/shell/LeftSideBar.qml
    ui/shell/AiDock.qml
    ui/features/project/ProjectMenuTrigger.qml
    ui/features/project/ProjectPage.qml
    ui/features/outline/OutlinePage.qml
    ui/features/outline/OutlineMasterPane.qml
    ui/features/outline/OutlineVolumePane.qml
    ui/features/outline/OutlineChapterPane.qml
    ui/features/outline/OutlineScenePane.qml
    ui/features/outline/OutlineChangesPane.qml
    ui/features/chapter/ChapterPage.qml
    ui/features/chapter/ReaderOverlay.qml
    ui/features/review/ReviewPage.qml
    ui/features/review/VersionCompare.qml
    ui/features/settings/SettingsPage.qml
    ui/features/settings/SettingsLorePane.qml
    ui/features/settings/SettingsCharacterPane.qml
    ui/features/settings/CharacterProgressionPane.qml
    ui/features/settings/LoreProgressionPane.qml
    ui/features/settings/SettingsRelationshipGraph.qml
    ui/features/dialogs/FormDialog.qml
    ui/features/dialogs/ConfirmDialog.qml
    ui/features/dialogs/CastDialog.qml
    ui/features/dialogs/ReferenceDialog.qml
    ui/features/dialogs/AppearanceDialog.qml
)

# Keep the public Moyu module paths unchanged after moving sources into ui/.
foreach(qml_file IN LISTS MOYU_QML_FILES)
    string(REGEX REPLACE "^ui/" "" qml_alias "${qml_file}")
    set_source_files_properties("${qml_file}" PROPERTIES QT_RESOURCE_ALIAS "${qml_alias}")
endforeach()

qt_add_qml_module(Moyu
    URI Moyu
    VERSION 1.0
    IMPORTS Moyu.Design
    QML_FILES ${MOYU_QML_FILES}
)

qt_add_resources(MOYU_RESOURCE_SOURCES res.qrc)
target_sources(Moyu PRIVATE ${MOYU_RESOURCE_SOURCES})

set_target_properties(Moyu PROPERTIES
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
)
target_link_libraries(Moyu PRIVATE Qt6::Quick Qt6::Qml Qt6::Concurrent QWindowKit::Quick MoyuDesign)

# Keep the expensive whole-program optimization and PCH out of iterative Debug builds.
include(CheckIPOSupported)
check_ipo_supported(RESULT MOYU_IPO_SUPPORTED OUTPUT MOYU_IPO_ERROR)
if(MOYU_IPO_SUPPORTED)
    set_property(TARGET Moyu PROPERTY INTERPROCEDURAL_OPTIMIZATION_RELEASE TRUE)
else()
    message(STATUS "Release IPO unavailable: ${MOYU_IPO_ERROR}")
endif()
target_precompile_headers(Moyu PRIVATE
    "$<$<CONFIG:Release>:${CMAKE_CURRENT_SOURCE_DIR}/pch.h>"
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

option(MOYU_UI_SMOKE "Enable local UI snapshot verification" OFF)
if(MOYU_UI_SMOKE)
    find_package(Qt6 6.10 REQUIRED COMPONENTS Test)
    target_sources(Moyu PRIVATE tests/uisnapshot.cpp tests/uisnapshot.h)
    target_compile_definitions(Moyu PRIVATE MOYU_UI_SMOKE)
    target_link_libraries(Moyu PRIVATE Qt6::Test)
endif()

if(WIN32)
    find_program(WINDEPLOYQT_EXECUTABLE NAMES windeployqt
        HINTS "${Qt6_DIR}/../../../bin"
        REQUIRED
    )
    add_custom_target(deployMoyu
        COMMAND "${WINDEPLOYQT_EXECUTABLE}"
            --no-translations
            --qmldir "${CMAKE_CURRENT_SOURCE_DIR}/ui"
            "$<TARGET_FILE:Moyu>"
        DEPENDS Moyu
        VERBATIM
    )
endif()

install(TARGETS Moyu BUNDLE DESTINATION . RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR} LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR})
