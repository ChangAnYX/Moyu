cmake_minimum_required(VERSION 3.21)
project(ModelMappingSmoke LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
find_package(Qt6 REQUIRED COMPONENTS Core Sql)

add_executable(model_mapping_smoke main.cpp)
target_include_directories(model_mapping_smoke PRIVATE "${CMAKE_CURRENT_LIST_DIR}/../..")
target_link_libraries(model_mapping_smoke PRIVATE Qt6::Core Qt6::Sql)
