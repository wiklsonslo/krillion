@echo off
rem build.bat -- Windows version of build.sh: assembles build\trivia.exe
rem Needs armips.exe on PATH, or:  set ARMIPS=C:\path\to\armips.exe
setlocal
cd /d "%~dp0"
if "%ARMIPS%"=="" set ARMIPS=armips
if not exist build mkdir build
if exist build\trivia.exe del build\trivia.exe

"%ARMIPS%" main.asm -sym build\trivia.sym -erroronwarning
if errorlevel 1 (
    echo BUILD FAILED
    exit /b 1
)
echo built build\trivia.exe
