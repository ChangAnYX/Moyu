qt_add_library(DesignKit STATIC)

file(GLOB DESIGN_KIT_QML_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/*.qml"
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/controls/*.qml"
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/icons/*.qml"
)
foreach(qml_file IN LISTS DESIGN_KIT_QML_FILES)
    file(RELATIVE_PATH qml_alias "${CMAKE_CURRENT_SOURCE_DIR}/qml" "${qml_file}")
    string(REGEX REPLACE "^(controls|icons)/" "" qml_alias "${qml_alias}")
    set_source_files_properties("${qml_file}" PROPERTIES QT_RESOURCE_ALIAS "${qml_alias}")
endforeach()
set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(qml/icons/Icons.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties("res/fonts/SegoeFluentIcons.ttf" PROPERTIES
    QT_RESOURCE_ALIAS "fonts/SegoeFluentIcons.ttf"
)
set_source_files_properties(qml/icons/IconCatalog.js PROPERTIES QT_RESOURCE_ALIAS "IconCatalog.js")

qt_add_qml_module(DesignKit
    URI DesignKit
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/DesignKit"
    QML_FILES ${DESIGN_KIT_QML_FILES}
    qml/controls/ToolButton.qml
    RESOURCES
        "res/fonts/SegoeFluentIcons.ttf"
        qml/icons/IconCatalog.js
)
target_link_libraries(DesignKit PRIVATE Qt6::Quick Qt6::Qml)
