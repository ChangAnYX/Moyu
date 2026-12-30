cmake_minimum_required(VERSION 3.21)
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
    project(WorkbenchKitStandalone VERSION 1.0 LANGUAGES CXX)
    set(CMAKE_CXX_STANDARD 20)
    find_package(Qt6 6.10 REQUIRED COMPONENTS Quick QuickControls2 Qml Test)
    qt_standard_project_setup(REQUIRES 6.10)
    include(CTest)
    add_subdirectory(../design-kit design-kit)
endif()

qt_add_library(WorkbenchKit STATIC)
set(workbench_qml
    qml/Workbench.qml qml/DockArea.qml qml/DockLayoutNode.qml
    qml/DockSlot.qml qml/DockDropOverlay.qml qml/FloatingToolWindow.qml)
foreach(file IN LISTS workbench_qml)
    get_filename_component(alias "${file}" NAME)
    set_source_files_properties("${file}" PROPERTIES QT_RESOURCE_ALIAS "${alias}")
endforeach()
qt_add_qml_module(WorkbenchKit
    URI WorkbenchKit VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/WorkbenchKit"
    QML_FILES ${workbench_qml}
    SOURCES
    src/WorkbenchController.h src/WorkbenchController.cpp
    src/core/ToolRegistry.h src/core/ToolRegistry.cpp
    src/layout/DockTree.h src/layout/DockTree.cpp
    src/layout/DockLayout.h src/layout/DockLayout.cpp
    src/runtime/ToolContentHost.h src/runtime/ToolContentHost.cpp
    src/window/HostWindowRegistry.h src/window/HostWindowRegistry.cpp
    src/window/ToolDragSession.h src/window/ToolDragSession.cpp
    src/persistence/LayoutPersistence.h src/persistence/LayoutPersistence.cpp)
target_include_directories(WorkbenchKit PUBLIC src)
target_link_libraries(WorkbenchKit PUBLIC Qt6::Quick Qt6::Qml Qt6::QuickControls2 DesignKit)

qt_add_executable(WorkbenchKitPlayground examples/main.cpp)
set_source_files_properties(examples/Main.qml PROPERTIES QT_RESOURCE_ALIAS Main.qml)
set_source_files_properties(examples/DemoTool.qml PROPERTIES QT_RESOURCE_ALIAS DemoTool.qml)
qt_add_qml_module(WorkbenchKitPlayground URI WorkbenchKit.Playground VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/WorkbenchKit/Playground"
    QML_FILES examples/Main.qml examples/DemoTool.qml)
target_link_libraries(WorkbenchKitPlayground PRIVATE WorkbenchKit WorkbenchKitplugin DesignKitplugin)

if(BUILD_TESTING)
    enable_testing()
    qt_add_executable(tst_workbench tests/tst_workbench.cpp)
    target_link_libraries(tst_workbench PRIVATE WorkbenchKit WorkbenchKitplugin DesignKitplugin Qt6::Test)
    add_test(NAME workbench_core COMMAND tst_workbench)
    set_tests_properties(workbench_core PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_CONTROLS_STYLE=Basic")
    add_test(NAME workbench_qml COMMAND WorkbenchKitPlayground --self-test)
    set_tests_properties(workbench_qml PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_CONTROLS_STYLE=Basic")
endif()
