@echo off
setlocal EnableDelayedExpansion
title Push the project to GitHub
cd /d "%~dp0"
where git >nul 2>&1
if errorlevel 1 (
  echo Git is not installed. Download it from https://git-scm.com/download/win , install it, then run this file again.
  pause
  exit /b 1
)
echo ==============================================================
echo  BEFORE YOU START: on github.com click  +  then  New repository
echo  Give it a name, leave every box EMPTY, click Create repository
echo  and copy its address (it looks like https://github.com/you/name.git)
echo ==============================================================
echo.
set /p GNAME=Your name: 
set /p GMAIL=Your GitHub e-mail: 
set /p REPO=Paste the repository address here: 
echo.
git config --global user.name "%GNAME%"
git config --global user.email "%GMAIL%"
findstr /c:"venv/" .gitignore >nul 2>&1 || echo venv/>>.gitignore
if not exist .git git init
git add .
git commit -m "Road Safety Authority project"
git branch -M main
git remote remove origin >nul 2>&1
git remote add origin "%REPO%"
echo.
echo Pushing... a browser window may open: sign in to GitHub and click Authorize.
git push -u origin main
if errorlevel 1 (
  echo.
  echo THE PUSH FAILED. Read the message above. Common causes: wrong address, the repository is not empty, or you did not sign in.
  pause
  exit /b 1
)
set "WEB=%REPO%"
if "%WEB:~-4%"==".git" set "WEB=%WEB:~0,-4%"
echo.
echo ==============================================================
echo  DONE. Your link for the lecturers and the reports:
echo  %WEB%
echo ==============================================================
echo Opening your repository and the page where you add collaborators...
start "" "%WEB%"
start "" "%WEB%/settings/access"
echo.
echo On the collaborators page click  Add people  and type your lecturers' GitHub names.
pause
