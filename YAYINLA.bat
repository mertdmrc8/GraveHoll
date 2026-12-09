@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "PATH=%PATH%;C:\Program Files\Git\cmd;C:\Program Files\GitHub CLI"
echo =======================================================
echo   GRAVEHOLL — GITHUB UZAKTAN GUNCELLEME YAYINLAYICI
echo =======================================================
echo.
set /p VER="Yeni surum numarasini girin (ornek: 1.0.1): "
if "%VER%"=="" (
    echo Surum bos olamaz!
    pause
    exit /b 1
)
set /p MSG="Guncelleme notu (ornek: Yeni harita ve dengeleme): "
if "%MSG%"=="" set "MSG=GraveHoll v%VER% guncellemesi"

powershell -NoProfile -Command "$j = Get-Content 'version.json' -Raw | ConvertFrom-Json; $j.version = '%VER%'; $j | ConvertTo-Json | Set-Content 'version.json' -Encoding UTF8"
git add -A
git commit -m "v%VER%: %MSG%"
git tag -f "v%VER%"
git push origin main
git push origin "v%VER%" --force
echo.
echo TAMAMLANDI! GitHub Actions otomatik olarak v%VER% icin yeni GraveHoll.exe derleyip yayinlayacak!
echo Oyuncular GUNCELLE.bat calistirarak v%VER% surumunu uzaktan indirebilir.
pause
