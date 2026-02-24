cmake_minimum_required(VERSION 3.21)

# automatic moc generation and binary dir includes
set(CMAKE_AUTOMOC ON)
set(CMAKE_INCLUDE_CURRENT_DIR ON)

project(QtMySQLPlugin VERSION 1.0.0 LANGUAGES CXX)

# avoid warning when including private Qt headers
add_compile_definitions(QT_NO_PRIVATE_MODULE_WARNING)

# UPDATE ONLY THE MYSQL FOLDER NAME WHEN YOU CHANGE VERSION
set(MYSQL_INCLUDE_DIR "${CMAKE_SOURCE_DIR}/mysql-8.0.43-winx64/include")
set(MYSQL_LIBRARY     "${CMAKE_SOURCE_DIR}/mysql-8.0.43-winx64/lib/libmysql.lib")

find_package(Qt6 REQUIRED COMPONENTS Core Sql Network)
find_package(Qt6 REQUIRED COMPONENTS SqlPrivate)

message(STATUS "Qt6 version   : ${Qt6Core_VERSION}")
message(STATUS "MySQL include : ${MYSQL_INCLUDE_DIR}")
message(STATUS "MySQL library : ${MYSQL_LIBRARY}")
message(STATUS "ENV INCLUDE: $ENV{INCLUDE}")
message(STATUS "ENV VCINSTALLDIR: $ENV{VCINSTALLDIR}")
message(STATUS "ENV VCToolsInstallDir: $ENV{VCToolsInstallDir}")
message(STATUS "ENV WindowsSdkDir: $ENV{WindowsSdkDir}")
message(STATUS "Implicit includes: ${CMAKE_CXX_IMPLICIT_INCLUDE_DIRECTORIES}")

# MySQL driver sources included in the project under /mysql (Qt 6.9.1)
# If you update Qt, re-download these files from:
# https://code.qt.io/cgit/qt/qtbase.git/tree/src/plugins/sqldrivers/mysql?h=v6.X.Y
set(MYSQL_DRIVER_SOURCES
    "${CMAKE_SOURCE_DIR}/mysql/qsql_mysql.cpp"
    "${CMAKE_SOURCE_DIR}/mysql/qsql_mysql_p.h"
    "${CMAKE_SOURCE_DIR}/mysql/main.cpp")

add_library(qsqlmysql MODULE)
target_sources(qsqlmysql PRIVATE ${MYSQL_DRIVER_SOURCES})

target_include_directories(qsqlmysql PRIVATE
    "${CMAKE_SOURCE_DIR}/mysql"
    "${MYSQL_INCLUDE_DIR}")

target_link_libraries(qsqlmysql PRIVATE
    Qt6::Core Qt6::Sql Qt6::Network Qt6::SqlPrivate ${MYSQL_LIBRARY})

# Derive MSVC include directory from the compiler path so we don't
# depend on environment variables which Qt Creator sometimes clears.
if(MSVC)
    get_filename_component(_msvc_bin "${CMAKE_CXX_COMPILER}" DIRECTORY)
    get_filename_component(_msvc_bin "${_msvc_bin}" DIRECTORY) # remove \x64
    get_filename_component(_msvc_bin "${_msvc_bin}" DIRECTORY) # remove \HostX64
    get_filename_component(_msvc_root "${_msvc_bin}" DIRECTORY) # root of MSVC 14.xxx
    set(_msvc_include "${_msvc_root}/include")
    if(EXISTS "${_msvc_include}")
        target_include_directories(qsqlmysql PRIVATE "${_msvc_include}")
    endif()
    # also add environment INCLUDE just in case
    target_include_directories(qsqlmysql PRIVATE $ENV{INCLUDE})
endif()

# also add any implicit include directories CMake knows about (e.g. from the compiler itself)
if(CMAKE_CXX_IMPLICIT_INCLUDE_DIRECTORIES)
    target_include_directories(qsqlmysql PRIVATE ${CMAKE_CXX_IMPLICIT_INCLUDE_DIRECTORIES})
endif()

target_compile_features(qsqlmysql PRIVATE cxx_std_17)

target_compile_definitions(qsqlmysql PRIVATE
    QT_NO_CAST_TO_ASCII QT_NO_CAST_FROM_ASCII QT_PLUGIN QT_SQL_LIB)

set(PLUGIN_OUTPUT_DIR "${CMAKE_BINARY_DIR}/plugins/sqldrivers")
set_target_properties(qsqlmysql PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${PLUGIN_OUTPUT_DIR}"
    LIBRARY_OUTPUT_DIRECTORY "${PLUGIN_OUTPUT_DIR}"
    OUTPUT_NAME "qsqlmysql"
    DEBUG_POSTFIX "d")

message(STATUS "Output plugin : ${PLUGIN_OUTPUT_DIR}")

# ---------------------------------------------------------------------------
# After build on Windows, copy MySQL client DLLs next to the plugin so an
# application loading the driver finds the correct runtime library.
# This mirrors the qmake QMAKE_POST_LINK logic from the original .pro example.
# ---------------------------------------------------------------------------
if(WIN32)
    # derive binary directory from lib path: could be lib or lib64
    get_filename_component(_mysql_libdir "${MYSQL_LIBRARY}" DIRECTORY)
    if(EXISTS "${_mysql_libdir}/libmysql.dll")
        add_custom_command(TARGET qsqlmysql POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                    "${_mysql_libdir}/libmysql.dll" "${PLUGIN_OUTPUT_DIR}/libmysql.dll"
            COMMENT "Copy libmysql.dll to plugin output"
        )
    endif()
    if(EXISTS "${_mysql_libdir}/libmysqld.dll")
        add_custom_command(TARGET qsqlmysql POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                    "${_mysql_libdir}/libmysqld.dll" "${PLUGIN_OUTPUT_DIR}/libmysqld.dll"
            COMMENT "Copy libmysqld.dll to plugin output"
        )
    endif()
endif()
