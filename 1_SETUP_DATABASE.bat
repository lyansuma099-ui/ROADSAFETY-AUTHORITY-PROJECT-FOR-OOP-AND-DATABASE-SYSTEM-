@echo off
title RSA - Step 1: build the database
REM Finds PostgreSQL automatically, asks for the postgres password, builds the database.
for /d %%D in ("C:\Program Files\PostgreSQL\*") do if exist "%%D\bin\psql.exe" set "PATH=%%D\bin;%PATH%"
where psql >nul 2>&1 || (echo PostgreSQL is not installed. Install PostgreSQL first. & pause & exit /b 1)
set /p PGPASSWORD=Type the postgres password you chose when installing PostgreSQL: 
cd /d "%~dp0backend"
call run_all.bat postgres
echo.
echo If you see "Database road_safety_db is ready." everything worked.
pause
