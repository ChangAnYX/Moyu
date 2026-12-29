qt_add_library(MarkdownKit STATIC)

file(GLOB MARKDOWN_KIT_QML_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/*.qml"
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/annotations/*.qml"
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/revisions/*.qml"
)
foreach(qml_file IN LISTS MARKDOWN_KIT_QML_FILES)
    file(RELATIVE_PATH qml_alias "${CMAKE_CURRENT_SOURCE_DIR}/qml" "${qml_file}")
    set_source_files_properties("${qml_file}" PROPERTIES QT_RESOURCE_ALIAS "${qml_alias}")
endforeach()

file(GLOB MARKDOWN_KIT_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.h"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp"
)

qt_add_qml_module(MarkdownKit
    URI MarkdownKit
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/MarkdownKit"
    QML_FILES ${MARKDOWN_KIT_QML_FILES}
    SOURCES ${MARKDOWN_KIT_SOURCES}
)

target_link_libraries(MarkdownKit PUBLIC Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2)
target_include_directories(MarkdownKit PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/src")

add_executable(MarkdownKitPlayground examples/main.cpp)
set_source_files_properties(examples/Main.qml PROPERTIES QT_RESOURCE_ALIAS "Main.qml")
qt_add_qml_module(MarkdownKitPlayground
    URI MarkdownKit.Playground
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/MarkdownKit/Playground"
    QML_FILES examples/Main.qml
)
target_link_libraries(MarkdownKitPlayground PRIVATE MarkdownKit MarkdownKitplugin Qt6::Quick Qt6::QuickControls2)

if(BUILD_TESTING)
    enable_testing()
    find_package(Qt6 6.10 REQUIRED COMPONENTS Test)
    file(GLOB MARKDOWN_KIT_TESTS CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/tests/tst_*.cpp")
    foreach(test_file IN LISTS MARKDOWN_KIT_TESTS)
        get_filename_component(test_name "${test_file}" NAME_WE)
        qt_add_executable(${test_name} "${test_file}")
        target_link_libraries(${test_name} PRIVATE MarkdownKit Qt6::Test Qt6::Quick)
        add_test(NAME ${test_name} COMMAND ${test_name})
    endforeach()
    qt_add_executable(tst_markdownqml tests/tst_markdownqml.cpp)
    target_link_libraries(tst_markdownqml PRIVATE MarkdownKit Qt6::Test Qt6::Quick Qt6::QuickControls2)
    add_test(NAME tst_markdownqml COMMAND tst_markdownqml)
endif()
