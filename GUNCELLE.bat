@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo =======================================================
echo   GRAVEHOLL: KALE SAVUNMASI — UZAKTAN GUNCELLEYICI
echo =======================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
"$ErrorActionPreference='Stop'; ^
$cfg = Get-Content 'version.json' -Raw | ConvertFrom-Json; ^
$repo = $cfg.repo; $cur = $cfg.version; $assetName = $cfg.asset_name; ^
Write-Host ('Mevcut Surum: v' + $cur + '  |  Depo: ' + $repo) -ForegroundColor Cyan; ^
$rel = Invoke-RestMethod -Uri ('https://api.github.com/repos/' + $repo + '/releases/latest') -Headers @{'User-Agent'='GraveHollUpdater'}; ^
$latest = ($rel.tag_name -replace '^v',''); ^
Write-Host ('GitHub Son Surum: v' + $latest) -ForegroundColor Yellow; ^
if ($latest -eq $cur -and (Test-Path $assetName)) { ^
  Write-Host 'Oyun zaten en guncel surumde!' -ForegroundColor Green; exit 0 ^
}; ^
$asset = $rel.assets | Where-Object { $_.name -eq $assetName } | Select-Object -First 1; ^
if (-not $asset) { Write-Host ('Release icinde ' + $assetName + ' bulunamadi!') -ForegroundColor Red; exit 1 }; ^
Write-Host ('Indiriliyor: ' + $asset.name + ' (' + [math]::Round($asset.size/1MB,1) + ' MB)...') -ForegroundColor Green; ^
$tmp = $assetName + '.new'; ^
Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $tmp -UseBasicParsing; ^
Move-Item -Force $tmp $assetName; ^
$cfg.version = $latest; ^
$cfg | ConvertTo-Json | Set-Content 'version.json' -Encoding UTF8; ^
Write-Host ('BASARILI! GraveHoll v' + $latest + ' surumune guncellendi!') -ForegroundColor Green;"
echo.
if exist "GraveHoll.exe" (
    set /p LAUNCH="Oyunu simdi baslatmak ister misiniz? (E/H): "
    if /I "%LAUNCH%"=="E" start "" "GraveHoll.exe"
) else (
    pause
)
