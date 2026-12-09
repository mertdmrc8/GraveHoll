@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "PATH=%PATH%;C:\Program Files\Git\cmd;C:\Program Files\GitHub CLI"
echo =======================================================
echo   GRAVEHOLL — PUBLIC GITHUB REPO & v1.0.0 YUKLEYICI
echo =======================================================
echo.
gh auth status >nul 2>&1
if errorlevel 1 (
    echo GitHub hesabina giris yapiliyor... (Tarayici acilacak)
    gh auth login --hostname github.com --git-protocol https --web
    if errorlevel 1 (
        echo Giris basarisiz oldu!
        pause
        exit /b 1
    )
)

for /f "delims=" %%u in ('gh api user -q .login') do set "GH_USER=%%u"
echo Giris yapilan GitHub kullanicisi: %GH_USER%

git config user.name "%GH_USER%"
git config user.email "%GH_USER%@users.noreply.github.com"

powershell -NoProfile -Command "$j = Get-Content 'version.json' -Raw | ConvertFrom-Json; $j.repo = '%GH_USER%/GraveHoll'; $j | ConvertTo-Json | Set-Content 'version.json' -Encoding UTF8"
copy /Y "version.json" "build\version.json" >nul
copy /Y "GUNCELLE.bat" "build\GUNCELLE.bat" >nul

git add -A
git commit -m "Configure GitHub remote updater for %GH_USER%/GraveHoll" >nul 2>&1

gh repo view "%GH_USER%/GraveHoll" >nul 2>&1
if errorlevel 1 (
    echo Public repo olusturuluyor: https://github.com/%GH_USER%/GraveHoll
    gh repo create GraveHoll --public --source=. --remote=origin --push --description "GraveHoll: Kale Savunmasi — Godot 4.7 2D Tower Defense (15 Unique Maps, Universal Merge, Synergies)"
) else (
    git remote remove origin >nul 2>&1
    git remote add origin "https://github.com/%GH_USER%/GraveHoll.git"
    git push -u origin main
)

echo.
echo v1.0.0 Release ve standalone GraveHoll.exe yukleniyor...
gh release view v1.0.0 >nul 2>&1
if errorlevel 1 (
    gh release create v1.0.0 "build\GraveHoll.exe" "build\GUNCELLE.bat" "build\version.json" --title "GraveHoll: Kale Savunmasi v1.0.0" --notes "Ilk tam surum: 15 benzersiz cok yollu & dusman uslu harita, 9 kule + evrensel merge, 6 sinerji, 28 animasyonlu dusman!"
) else (
    gh release upload v1.0.0 "build\GraveHoll.exe" "build\GUNCELLE.bat" "build\version.json" --clobber
)

echo.
echo =======================================================
echo   TAMAMLANDI!
echo   Repo:    https://github.com/%GH_USER%/GraveHoll
echo   Release: https://github.com/%GH_USER%/GraveHoll/releases/latest
echo   Artik yeni guncelleme atmak icin YAYINLA.bat yeterli!
echo =======================================================
pause
