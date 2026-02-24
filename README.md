# QtMySQL - Build the QMYSQL plugin for Qt 6 (Windows)

This CMake project compiles the Qt SQL plugin for MySQL (`qsqlmysql`) with no
external dependencies other than a MySQL C API and a Qt installation.

## Project structure

```
QtMySQL/
|-- CMakeLists.txt
|-- src/mysql/          <- sorgenti del driver (Qt 6.9.1)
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
  – this DLL already contains TLS support, so you do **not** need to ship
  `libssl`/`libcrypto` separately.

## MinGW notes

The `libmysql.lib` supplied by MySQL is built with MSVC, so it is **not ABI
compatible with MinGW**. To build the plugin with MinGW you must either
recompile the MySQL C client using MinGW or simply use the MSVC-built plugin
with the MSVC kit.
