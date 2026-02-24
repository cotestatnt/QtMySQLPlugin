@echo off
setlocal

set "ROOT=%~dp0"
set "ROOT=%ROOT:~0,-1%"
set "BUILD_DIR=%ROOT%\build\Desktop_Qt_6_10_2_MinGW_64_bit-Debug"
set "DEPLOY_APP_DIR=%~1"

set "QT_MINGW_DIR=D:\Qt\6.10.2\mingw_64"
set "MINGW_TOOLCHAIN_DIR=D:\Qt\Tools\mingw1310_64"
set "MINGW_BIN=%MINGW_TOOLCHAIN_DIR%\bin"
set "NINJA_BIN=D:\Qt\Tools\Ninja"

set "MYSQL_DLL=%ROOT%\mysql-8.0.43-winx64\lib\libmysql.dll"
set "MYSQL_LIBDIR=%ROOT%\mysql-8.0.43-winx64\lib"
set "MYSQL_MINGW_IMPORT_LIB=%MYSQL_LIBDIR%\libmysql_mingw.dll.a"

if not exist "%QT_MINGW_DIR%\bin\qmake.exe" (
    echo [ERROR] Qt MinGW non trovato in: %QT_MINGW_DIR%
    exit /b 1
)

if not exist "%MINGW_BIN%\g++.exe" (
    echo [ERROR] Toolchain MinGW non trovato in: %MINGW_BIN%
    exit /b 1
)

if not exist "%NINJA_BIN%\ninja.exe" (
    echo [ERROR] Ninja non trovato in: %NINJA_BIN%
    exit /b 1
)

if not exist "%MYSQL_DLL%" (
    echo [ERROR] Non trovo %MYSQL_DLL%
    exit /b 1
)

set "PATH=%NINJA_BIN%;%MINGW_BIN%;%QT_MINGW_DIR%\bin;%PATH%"

if not exist "%MYSQL_MINGW_IMPORT_LIB%" (
    echo [INFO] Genero import library MinGW da libmysql.dll ...
    pushd "%MYSQL_LIBDIR%"

    if exist "libmysql.def" del /f /q "libmysql.def"

    "%MINGW_BIN%\gendef.exe" libmysql.dll
    if errorlevel 1 (
        echo [ERROR] gendef fallito.
        popd
        exit /b 1
    )

    "%MINGW_BIN%\dlltool.exe" --dllname libmysql.dll --def libmysql.def --output-lib libmysql_mingw.dll.a
    if errorlevel 1 (
        echo [ERROR] dlltool fallito.
        popd
        exit /b 1
    )

    popd
)

if "%DEPLOY_APP_DIR%"=="" (
    cmake -S "%ROOT%" -B "%BUILD_DIR%" -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH="%QT_MINGW_DIR%" -DCMAKE_C_COMPILER="%MINGW_BIN%\gcc.exe" -DCMAKE_CXX_COMPILER="%MINGW_BIN%\g++.exe" -DMYSQL_LIBRARY="%MYSQL_MINGW_IMPORT_LIB%"
) else (
    cmake -S "%ROOT%" -B "%BUILD_DIR%" -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH="%QT_MINGW_DIR%" -DCMAKE_C_COMPILER="%MINGW_BIN%\gcc.exe" -DCMAKE_CXX_COMPILER="%MINGW_BIN%\g++.exe" -DMYSQL_LIBRARY="%MYSQL_MINGW_IMPORT_LIB%" -DQMYSQL_DEPLOY_APP_DIR="%DEPLOY_APP_DIR%"
)
if errorlevel 1 exit /b 1

cmake --build "%BUILD_DIR%" --target qsqlmysql
if errorlevel 1 exit /b 1

cmake --build "%BUILD_DIR%" --target bundle_qsqlmysql
if errorlevel 1 exit /b 1

if not "%DEPLOY_APP_DIR%"=="" (
    cmake --build "%BUILD_DIR%" --target deploy_qsqlmysql_to_app
    if errorlevel 1 exit /b 1

    if exist "%DEPLOY_APP_DIR%\qt.conf" del /f /q "%DEPLOY_APP_DIR%\qt.conf"

    echo.
    echo ===== Deploy summary: %DEPLOY_APP_DIR% =====
    echo [app root sql deps]
    if exist "%DEPLOY_APP_DIR%" (
        dir /b "%DEPLOY_APP_DIR%\libmysql.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\libssl-3-x64.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\libcrypto-3-x64.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\libgcc_s_seh-1.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\libstdc++-6.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\libwinpthread-1.dll" 2>nul
    )
    echo [sqldrivers]
    if exist "%DEPLOY_APP_DIR%\sqldrivers" (
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\qsqlmysql*.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\libqsqlmysql*.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\libmysql.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\libssl-3-x64.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\libcrypto-3-x64.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\libgcc_s_seh-1.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\libstdc++-6.dll" 2>nul
        dir /b "%DEPLOY_APP_DIR%\sqldrivers\libwinpthread-1.dll" 2>nul
    )
)

cmake --install "%BUILD_DIR%" --prefix "%BUILD_DIR%\install"
