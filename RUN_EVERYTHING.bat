@echo off
setlocal EnableDelayedExpansion
title Road Safety Authority - full setup
cd /d "%~dp0"
set "ROOT=%~dp0"
set "LOG=%ROOT%setup_log.txt"
echo Setup started > "%LOG%"

echo ================================================
echo  STEP 1 of 4 : find PostgreSQL
echo ================================================
set "PSQL="
for /d %%D in ("C:\Program Files\PostgreSQL\*") do if exist "%%D\bin\psql.exe" set "PSQL=%%D\bin\psql.exe"
if "%PSQL%"=="" (
  echo PostgreSQL was not found in C:\Program Files\PostgreSQL . Install PostgreSQL first.
  pause & exit /b 1
)
echo Found: %PSQL%
set /p PGPASSWORD=Type your postgres password and press Enter: 

echo.
echo ================================================
echo  STEP 2 of 4 : build the database
echo ================================================
REM the photo feature needs the new database; detect an old or missing one and rebuild it automatically
set "HASPHOTO="
for /f "usebackq delims=" %%R in (`psql -U postgres -d road_safety_db -tAc "SELECT 1 FROM information_schema.columns WHERE table_name='drivers' AND column_name='photo'" 2^>nul`) do set "HASPHOTO=%%R"
if "%HASPHOTO%"=="1" goto :askbuild
echo The database is missing or is the old version without photos - building it now.
set "BUILD=Y"
goto :checkbuild
:askbuild
set /p BUILD=Build the database again? Type N to keep your data, Y to reset everything, then Enter: 
:checkbuild
if /i not "%BUILD%"=="Y" goto :python
cd /d "%ROOT%backend\sql"
"%PSQL%" -U postgres -d postgres -v ON_ERROR_STOP=1 -f 01_create_database.sql
if errorlevel 1 goto :dberr
for %%F in (02_create_tables 03_sample_data 04_views 05_indexes 06_functions_procedures 07_triggers) do (
  echo Running %%F.sql
  "%PSQL%" -U postgres -d road_safety_db -v ON_ERROR_STOP=1 -q -f %%F.sql
  if errorlevel 1 goto :dberr
)
"%PSQL%" -U postgres -d road_safety_db -t -c "SELECT 'Drivers in database: ' || COUNT(*) FROM drivers;"
goto :python

:dberr
echo.
echo DATABASE STEP FAILED. Check the password, close pgAdmin, then run this file again.
pause & exit /b 1

:python
echo.
echo ================================================
echo  STEP 3 of 4 : find a suitable Python and install
echo ================================================
cd /d "%ROOT%frontend"
if exist venv\Scripts\python.exe (
  venv\Scripts\python.exe -c "import PyQt6.QtWidgets, psycopg2" >nul 2>&1
  if not errorlevel 1 (
    echo Program already installed.
    goto :run
  )
  echo Old environment is broken - recreating it.
  rmdir /s /q venv
)

set "PYC="
for %%C in ("py -3.12" "py -3.13" "py -3.11" "py -3.10" "python") do (
  if not defined PYC (
    %%~C -c "import struct,sys; sys.exit(0 if struct.calcsize('P')==8 and (3,9)<=sys.version_info[:2]<=(3,13) else 1)" >nul 2>&1
    if not errorlevel 1 set "PYC=%%~C"
  )
)
if not defined PYC (
  echo.
  echo NO SUITABLE PYTHON FOUND. You need 64-bit Python 3.9 to 3.13.
  echo Install Python 3.12 64-bit from python.org/downloads  - tick Add python.exe to PATH - then run this file again.
  pause & exit /b 1
)
echo Using: %PYC%
%PYC% -m venv venv
if errorlevel 1 ( echo Could not create the environment. & pause & exit /b 1 )
venv\Scripts\python.exe -m pip install --upgrade pip
venv\Scripts\python.exe -m pip install --only-binary :all: PyQt6 psycopg2-binary
if errorlevel 1 goto :piperr
goto :run

:piperr
echo.
echo ================================================
echo  INSTALL FAILED - the information below is saved in setup_log.txt
echo ================================================
(
  echo --- python
  venv\Scripts\python.exe --version
  venv\Scripts\python.exe -c "import struct,platform; print('bits:', struct.calcsize('P')*8, platform.machine())"
  echo --- pip
  venv\Scripts\python.exe -m pip --version
  echo --- available PyQt6
  venv\Scripts\python.exe -m pip index versions PyQt6
  echo --- internet test
  venv\Scripts\python.exe -c "import urllib.request as u; print(u.urlopen('https://pypi.org/simple/pyqt6/',timeout=15).status)"
) > "%LOG%" 2>&1
type "%LOG%"
echo.
echo Send me the text above (or the file setup_log.txt in the project folder).
pause & exit /b 1

:run
echo.
echo ================================================
echo  STEP 4 of 4 : start the program
echo ================================================
set "RSA_DB_PASSWORD=%PGPASSWORD%"
cd /d "%ROOT%frontend"
venv\Scripts\python.exe main.py
pause
