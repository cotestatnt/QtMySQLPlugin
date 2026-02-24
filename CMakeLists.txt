cmake_minimum_required(VERSION 3.21)

# automatic moc generation and binary dir includes
set(CMAKE_AUTOMOC ON)
set(CMAKE_INCLUDE_CURRENT_DIR ON)

project(QtMySQLPlugin VERSION 1.0.0 LANGUAGES CXX)

include(GNUInstallDirs)

# avoid warning when including private Qt headers
add_compile_definitions(QT_NO_PRIVATE_MODULE_WARNING)

# UPDATE ONLY THE MYSQL FOLDER NAME WHEN YOU CHANGE VERSION
set(MYSQL_ROOT_DIR "${CMAKE_SOURCE_DIR}/mysql-8.0.43-winx64" CACHE PATH "MySQL client SDK root directory")
set(MYSQL_INCLUDE_DIR "${MYSQL_ROOT_DIR}/include" CACHE PATH "MySQL include directory")
set(MYSQL_LIBRARY "${MYSQL_ROOT_DIR}/lib/libmysql.lib" CACHE FILEPATH "MySQL client import library")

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

# MySQL driver sources included in the project under /mysql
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

set(QMYSQL_BUNDLE_DIR "${CMAKE_BINARY_DIR}/qsqlmysql-bundle")
set(QMYSQL_DEPLOY_APP_DIR "" CACHE PATH "Application output directory where qsqlmysql bundle should be deployed")

# ---------------------------------------------------------------------------
# After build on Windows, copy MySQL client DLLs next to the plugin so an
# application loading the driver finds the correct runtime library.
# This mirrors the qmake QMAKE_POST_LINK logic from the original .pro example.
# ---------------------------------------------------------------------------
if(WIN32)
    # derive directories from the lib path
    get_filename_component(_mysql_libdir "${MYSQL_LIBRARY}" DIRECTORY)
    get_filename_component(_mysql_root   "${_mysql_libdir}" DIRECTORY)
    set(_mysql_bindir "${_mysql_root}/bin")

    foreach(_dll libmysql.dll libmysqld.dll)
        if(EXISTS "${_mysql_libdir}/${_dll}")
            add_custom_command(TARGET qsqlmysql POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${_mysql_libdir}/${_dll}" "${PLUGIN_OUTPUT_DIR}/${_dll}"
                COMMENT "Copy ${_dll} to plugin output"
            )

            install(FILES "${_mysql_libdir}/${_dll}"
                DESTINATION "${CMAKE_INSTALL_LIBDIR}/qt6/plugins/sqldrivers"
                COMPONENT Runtime)
        endif()
    endforeach()

    # OpenSSL DLLs shipped with MySQL (required by libmysql.dll at runtime)
    foreach(_dll libssl-3-x64.dll libcrypto-3-x64.dll)
        if(EXISTS "${_mysql_bindir}/${_dll}")
            add_custom_command(TARGET qsqlmysql POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${_mysql_bindir}/${_dll}" "${PLUGIN_OUTPUT_DIR}/${_dll}"
                COMMENT "Copy ${_dll} to plugin output"
            )

            install(FILES "${_mysql_bindir}/${_dll}"
                DESTINATION "${CMAKE_INSTALL_LIBDIR}/qt6/plugins/sqldrivers"
                COMPONENT Runtime)
        endif()
    endforeach()

    if(MINGW)
        get_filename_component(_mingw_bindir "${CMAKE_CXX_COMPILER}" DIRECTORY)

        foreach(_dll libgcc_s_seh-1.dll libstdc++-6.dll libwinpthread-1.dll)
            if(EXISTS "${_mingw_bindir}/${_dll}")
                add_custom_command(TARGET qsqlmysql POST_BUILD
                    COMMAND ${CMAKE_COMMAND} -E copy_if_different
                            "${_mingw_bindir}/${_dll}" "${PLUGIN_OUTPUT_DIR}/${_dll}"
                    COMMENT "Copy ${_dll} to plugin output"
                )

                install(FILES "${_mingw_bindir}/${_dll}"
                    DESTINATION "${CMAKE_INSTALL_LIBDIR}/qt6/plugins/sqldrivers"
                    COMPONENT Runtime)
            endif()
        endforeach()
    endif()

    # Self-contained bundle for quick reuse in other projects.
    # Output layout:
    #   qsqlmysql-bundle/
    #     sqldrivers/ (plugin + MySQL/OpenSSL deps)
    #     bin/        (Qt runtime DLLs needed by the plugin)
    add_custom_target(bundle_qsqlmysql
        COMMAND ${CMAKE_COMMAND} -E rm -rf "${QMYSQL_BUNDLE_DIR}"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${QMYSQL_BUNDLE_DIR}/sqldrivers"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${QMYSQL_BUNDLE_DIR}/bin"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "$<TARGET_FILE:qsqlmysql>"
                "${QMYSQL_BUNDLE_DIR}/sqldrivers/"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "$<TARGET_FILE:Qt6::Sql>"
                "${QMYSQL_BUNDLE_DIR}/bin/"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "$<TARGET_FILE:Qt6::Core>"
                "${QMYSQL_BUNDLE_DIR}/bin/"
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "$<TARGET_FILE:Qt6::Network>"
                "${QMYSQL_BUNDLE_DIR}/bin/"
        DEPENDS qsqlmysql
        COMMENT "Create reusable qsqlmysql bundle in ${QMYSQL_BUNDLE_DIR}"
    )

    foreach(_dll libmysql.dll libmysqld.dll)
        if(EXISTS "${_mysql_libdir}/${_dll}")
            add_custom_command(TARGET bundle_qsqlmysql POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${_mysql_libdir}/${_dll}" "${QMYSQL_BUNDLE_DIR}/sqldrivers/${_dll}"
            )
        endif()
    endforeach()

    foreach(_dll libssl-3-x64.dll libcrypto-3-x64.dll)
        if(EXISTS "${_mysql_bindir}/${_dll}")
            add_custom_command(TARGET bundle_qsqlmysql POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${_mysql_bindir}/${_dll}" "${QMYSQL_BUNDLE_DIR}/sqldrivers/${_dll}"
            )
        endif()
    endforeach()

    if(MINGW)
        foreach(_dll libgcc_s_seh-1.dll libstdc++-6.dll libwinpthread-1.dll)
            if(EXISTS "${_mingw_bindir}/${_dll}")
                add_custom_command(TARGET bundle_qsqlmysql POST_BUILD
                    COMMAND ${CMAKE_COMMAND} -E copy_if_different
                            "${_mingw_bindir}/${_dll}" "${QMYSQL_BUNDLE_DIR}/sqldrivers/${_dll}"
                )
            endif()
        endforeach()
    endif()

    if(QMYSQL_DEPLOY_APP_DIR)
        add_custom_target(deploy_qsqlmysql_to_app
            COMMAND ${CMAKE_COMMAND} -E make_directory "${QMYSQL_DEPLOY_APP_DIR}"
            COMMAND ${CMAKE_COMMAND} -E make_directory "${QMYSQL_DEPLOY_APP_DIR}/sqldrivers"
            COMMAND ${CMAKE_COMMAND} -E copy_directory
                    "${QMYSQL_BUNDLE_DIR}/sqldrivers"
                    "${QMYSQL_DEPLOY_APP_DIR}/sqldrivers"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${QMYSQL_BUNDLE_DIR}/sqldrivers/libmysql.dll"
                "${QMYSQL_DEPLOY_APP_DIR}/"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${QMYSQL_BUNDLE_DIR}/sqldrivers/libssl-3-x64.dll"
                "${QMYSQL_DEPLOY_APP_DIR}/"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${QMYSQL_BUNDLE_DIR}/sqldrivers/libcrypto-3-x64.dll"
                "${QMYSQL_DEPLOY_APP_DIR}/"
                COMMAND ${CMAKE_COMMAND} -E rm -f
                    "${QMYSQL_DEPLOY_APP_DIR}/sqldrivers/Qt6Core.dll"
                    "${QMYSQL_DEPLOY_APP_DIR}/sqldrivers/Qt6Sql.dll"
            DEPENDS bundle_qsqlmysql
            COMMENT "Deploy SQL driver files to ${QMYSQL_DEPLOY_APP_DIR}/sqldrivers"
        )

        if(MINGW)
            add_custom_command(TARGET deploy_qsqlmysql_to_app POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${QMYSQL_BUNDLE_DIR}/sqldrivers/libgcc_s_seh-1.dll"
                "${QMYSQL_DEPLOY_APP_DIR}/"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${QMYSQL_BUNDLE_DIR}/sqldrivers/libstdc++-6.dll"
                "${QMYSQL_DEPLOY_APP_DIR}/"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${QMYSQL_BUNDLE_DIR}/sqldrivers/libwinpthread-1.dll"
                "${QMYSQL_DEPLOY_APP_DIR}/"
            COMMENT "Copy MinGW runtime SQL deps to app root"
            )
        endif()
    else()
        add_custom_target(deploy_qsqlmysql_to_app
            COMMAND ${CMAKE_COMMAND} -E echo "QMYSQL_DEPLOY_APP_DIR is empty."
            COMMAND ${CMAKE_COMMAND} -E echo "Configure with -DQMYSQL_DEPLOY_APP_DIR=<your-app-build-dir>"
            COMMAND ${CMAKE_COMMAND} -E false
            DEPENDS bundle_qsqlmysql
        )
    endif()
endif()

install(TARGETS qsqlmysql
    RUNTIME DESTINATION "${CMAKE_INSTALL_LIBDIR}/qt6/plugins/sqldrivers"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}/qt6/plugins/sqldrivers"
    COMPONENT Runtime)

if(WIN32)
    install(FILES "$<TARGET_FILE:Qt6::Sql>" "$<TARGET_FILE:Qt6::Core>" "$<TARGET_FILE:Qt6::Network>"
        DESTINATION "${CMAKE_INSTALL_BINDIR}"
        COMPONENT Runtime)
endif()
