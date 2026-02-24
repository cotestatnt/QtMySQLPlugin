# QtMySQL - Build the QMYSQL plugin for Qt 6 (Windows)

This CMake project compiles the Qt SQL plugin for MySQL (`qsqlmysql`) with no
external dependencies other than a MySQL C API and a Qt installation.

## Project structure

```
QtMySQL/
|-- CMakeLists.txt
|-- mysql/              <- sorgenti del driver (Qt 6.x)
|   |-- qsql_mysql.cpp
|   |-- qsql_mysql_p.h
|   |-- main.cpp
|   \-- mysql.json
\-- mysql-8.0.43-winx64/ <- MySQL C API (include + lib)
    |-- include/
    \-- lib/
```

## Using in Qt Creator

1. Open Qt Creator and choose **File → Open File or Project…** then select
   `CMakeLists.txt`.
2. Pick one of your installed Qt kits (for example "Desktop Qt 6.9.1 MSVC 2022
   64-bit"). No additional CMake variables are required; the project already
   includes the driver sources and computes the necessary paths.
3. Configure and build the `qsqlmysql` target. Qt Creator will run `moc` and set
   include paths automatically.
4. The plugin DLL is generated in the build directory:
   `build-<kit>/plugins/sqldrivers/qsqlmysql.dll` (the debug build produces
   `qsqlmysqld.dll`). The build works directly in Qt Creator; explicit Developer
   Command Prompt environment is not necessary because the MSVC include folder
   is derived from the compiler path.

## Reusable output (no manual copy/paste)

The project now provides two deployment flows:

1. `bundle_qsqlmysql` target (recommended for quick reuse):
   - creates `build-<kit>/qsqlmysql-bundle/`
   - `sqldrivers/` contains `qsqlmysql[d].dll` + MySQL/OpenSSL dependencies
   - `bin/` contains Qt runtime DLLs required by the plugin (`Qt6Core[d]`,
     `Qt6Sql[d]`, `Qt6Network[d]`)
2. `cmake --install`:
   - installs plugin under `lib/qt6/plugins/sqldrivers`
   - installs Qt runtime DLLs under `bin/`
3. `deploy_qsqlmysql_to_app` target:
   - copies only SQL-driver-related files into `<app>/sqldrivers`
    - copies SQL dependencies to `<app>` root (`libmysql`, `libssl`, `libcrypto`)
    - for MinGW also copies `<app>` root runtime deps
       (`libgcc_s_seh-1`, `libstdc++-6`, `libwinpthread-1`)
    - does not copy Qt DLLs into `<app>` root
   - for MinGW, also includes `libgcc_s_seh-1.dll`, `libstdc++-6.dll`,
     `libwinpthread-1.dll` in `<app>/sqldrivers`

To use in another project/app deployment:
- copy `qsqlmysql-bundle/sqldrivers` into your app `sqldrivers` folder
- copy `qsqlmysql-bundle/bin/*.dll` into your app root (or ensure they are in `PATH`)

From terminal:

```powershell
cmake --build <build-dir> --target bundle_qsqlmysql
```

Direct deploy to an application output directory:

```powershell
cmake -S . -B <build-dir> -DQMYSQL_DEPLOY_APP_DIR="D:/path/to/your/app/build"
cmake --build <build-dir> --target deploy_qsqlmysql_to_app
```

Or use the helper script in the repo root (MSVC env + build + bundle + install):

```bat
run_cmake_with_vcvars.bat
```

Helper script with direct deploy in one command:

```bat
run_cmake_with_vcvars.bat "D:\path\to\your\app\build"
```

Equivalent MinGW helper script:

```bat
run_cmake_with_mingw.bat
run_cmake_with_mingw.bat "D:\path\to\your\app\build"
```

The MinGW script automatically generates a MinGW import library
`libmysql_mingw.dll.a` from `libmysql.dll` (using `gendef` + `dlltool`) and
uses it for linking.

## Updating Qt (e.g. 6.9.1 → 6.10.0)

1. Install the new Qt version and add its kit in Qt Creator.
2. Replace the files in `mysql/` with the ones matching the new Qt version,
   available here:
   `https://code.qt.io/cgit/qt/qtbase.git/tree/src/plugins/sqldrivers/mysql?h=v6.10.0`
   (or download them with PowerShell using `Invoke-WebRequest`).
3. Re-run CMake with the new kit in Qt Creator; rebuild.

## Updating the MySQL C API

1. Copy the new MySQL C API folder (e.g. `mysql-8.4.0-winx64`) into the
   project directory.
2. Modify the two `set(...)` lines at the top of `CMakeLists.txt` to point
   to the new include and library paths, for example:
   ```cmake
   set(MYSQL_INCLUDE_DIR "${CMAKE_SOURCE_DIR}/mysql-8.4.0-winx64/include")
   set(MYSQL_LIBRARY     "${CMAKE_SOURCE_DIR}/mysql-8.4.0-winx64/lib/libmysql.lib")
   ```

## Encrypted connections (TLS/SSL)

Recent MySQL 8.x releases enable TLS by default. The plugin itself requires no
special configuration; the `libmysql.dll` client library handles the
encryption internally. When distributing your application include:

- `qsqlmysql.dll` (from `plugins/sqldrivers/`)
- `libmysql.dll` (from the `mysql-8.0.43-winx64/lib/` directory)
- `libssl-3-x64.dll` and `libcrypto-3-x64.dll` (from `mysql-8.0.43-winx64/bin/`)
   because `libmysql.dll` depends on them at runtime.

## MinGW notes

The `libmysql.lib` shipped by MySQL is MSVC-oriented and usually not suitable
for direct MinGW linking. This project handles it by generating
`libmysql_mingw.dll.a` from `libmysql.dll` in the MinGW helper script.
