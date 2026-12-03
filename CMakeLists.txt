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

find_package(Qt6 6.10 REQUIRED COMPONENTS Quick QuickControls2 Qml Concurrent Sql)
qt_standard_project_setup(REQUIRES 6.10)

set(QWINDOWKIT_BUILD_STATIC ON CACHE BOOL "Build QWindowKit statically" FORCE)
set(QWINDOWKIT_BUILD_WIDGETS OFF CACHE BOOL "Build QWindowKit Widgets module" FORCE)
set(QWINDOWKIT_BUILD_QUICK ON CACHE BOOL "Build QWindowKit Quick module" FORCE)
set(QWINDOWKIT_BUILD_EXAMPLES OFF CACHE BOOL "Build QWindowKit examples" FORCE)
set(QWINDOWKIT_BUILD_TESTS OFF CACHE BOOL "Build QWindowKit tests" FORCE)
set(QWINDOWKIT_INSTALL OFF CACHE BOOL "Install QWindowKit" FORCE)
add_subdirectory(third_party/qwindowkit EXCLUDE_FROM_ALL)

add_subdirectory(design-kit)
add_subdirectory(moyu-app)
