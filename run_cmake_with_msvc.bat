@echo off
setlocal

call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"

set "ROOT=%~dp0"
set "ROOT=%ROOT:~0,-1%"
set "BUILD_DIR=%ROOT%\build\Desktop_Qt_6_10_2_MSVC2022_64bit-Debug"
set "DEPLOY_APP_DIR=%~1"

if "%DEPLOY_APP_DIR%"=="" (
	cmake -S "%ROOT%" -B "%BUILD_DIR%" -G Ninja -DCMAKE_BUILD_TYPE=Debug
) else (
	cmake -S "%ROOT%" -B "%BUILD_DIR%" -G Ninja -DCMAKE_BUILD_TYPE=Debug -DQMYSQL_DEPLOY_APP_DIR="%DEPLOY_APP_DIR%"
)
if errorlevel 1 exit /b 1

cmake --build "%BUILD_DIR%" --target qsqlmysql
if errorlevel 1 exit /b 1

cmake --build "%BUILD_DIR%" --target bundle_qsqlmysql
if errorlevel 1 exit /b 1

if not "%DEPLOY_APP_DIR%"=="" (
	cmake --build "%BUILD_DIR%" --target deploy_qsqlmysql_to_app
	if errorlevel 1 exit /b 1
)

cmake --install "%BUILD_DIR%" --prefix "%BUILD_DIR%\install"
