cmake_minimum_required(VERSION 3.25)
project(native LANGUAGES CXX ASM_MASM)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_MSVC_RUNTIME_LIBRARY MultiThreaded$<$<CONFIG:Debug>:Debug>)  # 不要求玩家装运行库
add_compile_options($<$<COMPILE_LANGUAGE:CXX>:/utf-8> $<$<COMPILE_LANGUAGE:CXX>:/W4> $<$<COMPILE_LANGUAGE:CXX>:/WX> $<$<COMPILE_LANGUAGE:CXX>:/permissive->)
add_compile_definitions(NOMINMAX WIN32_LEAN_AND_MEAN)

if(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(arch x64)
else()
    set(arch x86)
    set(CMAKE_ASM_MASM_FLAGS "${CMAKE_ASM_MASM_FLAGS} /safeseh")
endif()

add_library(loader SHARED loader/main.cpp loader/hooks.cpp loader/imports.cpp loader/symbols.cpp loader/forwards.asm loader/forwards.def)
target_include_directories(loader PRIVATE include loader)
target_link_libraries(loader PRIVATE dbghelp delayimp)
# 其他程序也会载入这个 DLL，用到符号时才载入 dbghelp
target_link_options(loader PRIVATE /DELAYLOAD:dbghelp.dll /NOIMPLIB)
set_target_properties(loader PROPERTIES OUTPUT_NAME winhttp)

# DLL 插件：native/<id>/<id>.cpp 编译成 plugins/<id>/<id>_<arch>.dll
foreach(id IN ITEMS bridge engine limits prop_rigs)
    add_library(${id} SHARED ${id}/${id}.cpp)
    target_include_directories(${id} PRIVATE include)
    target_link_options(${id} PRIVATE /NOIMPLIB)
    set_target_properties(${id} PROPERTIES OUTPUT_NAME ${id}_${arch})
    # 和 plugin.lua 放在一起，plugins 文件夹可以直接复制进游戏
    install(TARGETS ${id} RUNTIME DESTINATION ${CMAKE_SOURCE_DIR}/plugins/${id})
endforeach()

target_sources(bridge PRIVATE loader/imports.cpp)
if(arch STREQUAL "x64")
    target_sources(engine PRIVATE engine/invoke.asm)
endif()

# AI 客户端启动的转发程序，和游戏的位数无关，只编译一份
if(arch STREQUAL "x64")
    add_executable(warband_mcp bridge/relay.cpp)
    install(TARGETS warband_mcp RUNTIME DESTINATION ${CMAKE_SOURCE_DIR}/plugins/bridge)
endif()

install(TARGETS loader RUNTIME DESTINATION ${arch})

if(BUILD_TESTING)
    add_executable(native_test tests/native_test.cpp loader/hooks.cpp loader/imports.cpp loader/symbols.cpp)
    target_include_directories(native_test PRIVATE loader)
    target_link_libraries(native_test PRIVATE dbghelp winhttp)
    # 生成 .pdb，同时保留发布版的优化
    target_compile_options(native_test PRIVATE /Zi)
    target_link_options(native_test PRIVATE /DEBUG /OPT:REF,NOICF)
    add_dependencies(native_test loader)
    add_test(NAME native_test COMMAND native_test)
endif()
