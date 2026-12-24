@echo off
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Khong tim thay Godot: "%GODOT%"
  pause
  exit /b 1
)
rem Chay voi --path khong tu import lai asset: sau khi pull phai import de khong dung anh cu trong .godot
echo Dang cap nhat asset, lan dau sau khi pull co the lau...
start "" /b /wait "%GODOT%" --headless --path "%~dp0godot" --import
if errorlevel 1 (
  echo Import asset loi, xem thong bao o tren.
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0godot" %*
