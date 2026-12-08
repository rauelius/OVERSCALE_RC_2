@echo off
rem Starts the game with the OpenGL renderer (for older graphics cards or a black screen).
start "" "%~dp0OverscaleRC2.exe" --rendering-driver opengl3
