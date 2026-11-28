@echo off
cd /d "%~dp0"
where py >nul 2>nul && (py -3 play_gui.py) || (python play_gui.py)
