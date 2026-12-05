@echo off
title RSA - Step 2: start the program
cd /d "%~dp0frontend"
set PY=python
python --version >nul 2>&1 || set PY=py
if not exist venv (
  echo Setting up Python for the first time - this takes 1-3 minutes, internet needed...
  %PY% -m venv venv || (echo Python not found. & pause & exit /b 1)
  call venv\Scripts\activate
  python -m pip install --upgrade pip
  pip install -r requirements.txt || (echo Install failed. & pause & exit /b 1)
) else (
  call venv\Scripts\activate
)
set /p RSA_DB_PASSWORD=Type the postgres password: 
python main.py
pause
