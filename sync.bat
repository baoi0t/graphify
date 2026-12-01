@echo off
cd /d "%%~dp0"
lune run export.luau
del /q game.rbxl game.rbxlx 2>nul
git add .
git commit -m "Sync Roblox scripts: %Wed 12/02/2026% % 5:11:27.52%"
git push -u origin main
