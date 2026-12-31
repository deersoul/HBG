@echo off
cd /d "%~dp0"
if not exist build\web\main.dart.js (
  echo Missing build\web. Run flutter build web --no-web-resources-cdn first.
  pause
  exit /b 1
)
echo http://127.0.0.1:8731/
python -m http.server 8731 --bind 127.0.0.1 --directory build/web
pause
