add_library(plugin_base INTERFACE)
target_sources(plugin_base INTERFACE
    "plugins/Base/dllmain.cpp"
    "plugins/Base/PluginApi.cpp"
    "plugins/Base/stl.h"
    "plugins/Base/ToolboxPlugin.h"
    "plugins/Base/ToolboxPlugin.cpp"
    "plugins/Base/PluginUtils.h"
    "plugins/Base/PluginUtils.cpp"
    "plugins/Base/ToolboxUIPlugin.h"
    "plugins/Base/ToolboxUIPlugin.cpp"
    "GWToolboxdll/RectF.h"
    "GWToolboxdll/MinimapPlugin.h"
    "GWToolboxdll/PluginApi.h"
    # Compiled into each plugin DLL: plugins get their own SettingsDoc/ToolboxIni (not exported by GWToolboxdll).
    "GWToolboxdll/ToolboxIni.cpp"
    "GWToolboxdll/Utils/SettingsDoc.cpp")
# Plugins use GWToolboxdll's headers only: everything they need from the toolbox goes through PluginApi.h.
target_include_directories(plugin_base INTERFACE
    "plugins/Base"
    "GWToolboxdll"
    )
target_link_libraries(plugin_base INTERFACE
    imgui
    glaze::glaze
    gwca
    IconFontCppHeaders
    )
target_compile_definitions(plugin_base INTERFACE BUILD_DLL)

# Experimental: plugins bind gwca_open.dll (the open GWCA, next to the plugin) instead of the toolbox's gwca.dll.
option(GWTOOLBOX_PLUGINS_OPEN_GWCA "Plugins use gwca_open.dll from the plugins folder" OFF)
if(GWTOOLBOX_PLUGINS_OPEN_GWCA)
    target_compile_definitions(plugin_base INTERFACE GWTOOLBOX_PLUGINS_OPEN_GWCA)
endif()

macro(add_tb_plugin PLUGIN)
    add_library(${PLUGIN} SHARED)
    file(GLOB SOURCES CONFIGURE_DEPENDS
        "${PROJECT_SOURCE_DIR}/plugins/${PLUGIN}/*.h"
        "${PROJECT_SOURCE_DIR}/plugins/${PLUGIN}/*.cpp")
    target_sources(${PLUGIN} PRIVATE ${SOURCES})
    target_include_directories(${PLUGIN} PRIVATE "${PROJECT_SOURCE_DIR}/plugins/${PLUGIN}")
    target_link_libraries(${PLUGIN} PRIVATE plugin_base)
    set_target_properties(${PLUGIN} PROPERTIES PREFIX "")
    set_target_properties(${PLUGIN} PROPERTIES FOLDER "plugins/")
endmacro()

option(GWTOOLBOX_BUILD_EXAMPLE_PLUGIN "Build the ExamplePlugin sample (plugin-author reference; skipped in CI to save build time and keep it out of release artifacts)" ON)
if(GWTOOLBOX_BUILD_EXAMPLE_PLUGIN)
    add_tb_plugin(ExamplePlugin)
endif()

if(EXISTS "${PROJECT_SOURCE_DIR}/plugins/speedrun/CMakeLists.txt")
    set(SPEEDRUN_GWCA_HEADERS "${GWTOOLBOX_GWCA_HEADERS}" CACHE STRING "Follows GWTOOLBOX_GWCA_HEADERS" FORCE)
    set(SPEEDRUN_OPEN_GWCA_DIR "${GWCA_OPEN_SOURCE_DIR}" CACHE PATH "Follows GWCA_OPEN_SOURCE_DIR" FORCE)
    add_subdirectory(plugins/speedrun)
endif()

# gwca_open stubs the exports it doesn't implement (they return zero), so each plugin's link also checks its sources for
# those: a plugin that uses one fails its build and its dll is deleted. (A linker launcher, because POST_BUILD commands
# can only be added in the directory that creates the target.)
if(GWTOOLBOX_PLUGINS_OPEN_GWCA)
    include(gwca)
    if(NOT EXISTS "${GWCA_OPEN_SOURCE_DIR}/tools/plugin_exports.py")
        message(FATAL_ERROR "GWTOOLBOX_PLUGINS_OPEN_GWCA needs the gwca_open checkout: set GWCA_OPEN_SOURCE_DIR")
    endif()
    if(NOT CMAKE_EXPORT_COMPILE_COMMANDS)
        message(FATAL_ERROR "GWTOOLBOX_PLUGINS_OPEN_GWCA needs CMAKE_EXPORT_COMPILE_COMMANDS")
    endif()
    find_package(Python3 REQUIRED COMPONENTS Interpreter)
    set(open_gwca_plugins)
    if(TARGET ExamplePlugin)
        list(APPEND open_gwca_plugins ExamplePlugin)
    endif()
    if(EXISTS "${PROJECT_SOURCE_DIR}/plugins/speedrun/CMakeLists.txt")
        get_property(speedrun_targets DIRECTORY plugins/speedrun PROPERTY BUILDSYSTEM_TARGETS)
        foreach(target IN LISTS speedrun_targets)
            get_target_property(type ${target} TYPE)
            get_target_property(libraries ${target} LINK_LIBRARIES)
            if(type STREQUAL "SHARED_LIBRARY" AND "plugin_base" IN_LIST libraries)
                list(APPEND open_gwca_plugins ${target})
            endif()
        endforeach()
    endif()
    foreach(plugin IN LISTS open_gwca_plugins)
        set_property(TARGET ${plugin} PROPERTY CXX_LINKER_LAUNCHER
            "${Python3_EXECUTABLE};${GWCA_OPEN_SOURCE_DIR}/tools/check_plugin_link.py;${PROJECT_SOURCE_DIR};${CMAKE_BINARY_DIR};${plugin};$<TARGET_FILE:${plugin}>")
    endforeach()
endif()
