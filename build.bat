@echo off
REM Windows CMD build script (does not require GNU Make).
if not exist build mkdir build
if not exist output mkdir output

bison -d -o build\parser.cpp src\parser.y
if exist build\parser.h if not exist build\parser.hpp copy /Y build\parser.h build\parser.hpp >nul

flex -o build\lexer.cpp src\text.l

g++ -std=c++17 -Wall -Wextra -Wno-register -Wno-unused-function -Ibuild -Isrc src\main.cpp src\error.cpp build\parser.cpp build\lexer.cpp -o build\compiler.exe

if errorlevel 1 (
    echo Build failed.
    exit /b 1
)

echo Build succeeded: build\compiler.exe
echo Run: build\compiler.exe src\input.txt
