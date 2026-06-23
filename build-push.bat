@echo off
setlocal enabledelayedexpansion

REM ============================================================
REM  Build image + push ke ECR + update Lambda. Jalankan double-click
REM  atau dari Command Prompt. Sesuaikan variabel di bawah bila perlu.
REM ============================================================
set REGION=ap-southeast-1
set REGISTRY=584822523018.dkr.ecr.ap-southeast-1.amazonaws.com
set REPO=pwos-watermanagement
set ECR=%REGISTRY%/%REPO%


REM Jalankan dari folder script ini (root project, tempat Dockerfile)
cd /d "%~dp0"

echo.
echo [1/4] Login ke ECR...
aws ecr get-login-password --region %REGION% | docker login --username AWS --password-stdin %REGISTRY%
if errorlevel 1 goto :error


echo.
echo [3/4] Build ^& push image (Lambda-compatible: tanpa provenance/sbom, amd64)...
docker buildx build --provenance=false --sbom=false --platform linux/amd64 -t %ECR%:latest --push .
if errorlevel 1 goto :error


exit /b 1
