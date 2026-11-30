qt_add_library(DesignKit STATIC)

file(GLOB DESIGN_KIT_QML_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/*.qml"
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/controls/*.qml"
)
foreach(qml_file IN LISTS DESIGN_KIT_QML_FILES)
    file(RELATIVE_PATH qml_alias "${CMAKE_CURRENT_SOURCE_DIR}/qml" "${qml_file}")
    if(qml_alias MATCHES "^controls/")
        string(SUBSTRING "${qml_alias}" 9 -1 qml_alias)
    endif()
    set_source_files_properties("${qml_file}" PROPERTIES QT_RESOURCE_ALIAS "${qml_alias}")
endforeach()
set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(DesignKit
    URI DesignKit
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/DesignKit"
    QML_FILES ${DESIGN_KIT_QML_FILES}
)
target_link_libraries(DesignKit PRIVATE Qt6::Quick Qt6::Qml)
