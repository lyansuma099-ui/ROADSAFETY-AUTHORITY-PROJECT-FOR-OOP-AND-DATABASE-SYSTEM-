@echo off
REM Builds the Road Safety Authority database on Windows.
REM Usage: run_all.bat [pg_user]      (psql must be in your PATH)
set PGU=%1
if "%PGU%"=="" set PGU=postgres
set DIR=%~dp0sql
psql -U %PGU% -d postgres -v ON_ERROR_STOP=1 -f "%DIR%\01_create_database.sql" || goto :err
for %%F in (02_create_tables 03_sample_data 04_views 05_indexes 06_functions_procedures 07_triggers) do (
  echo Running %%F.sql
  psql -U %PGU% -d road_safety_db -v ON_ERROR_STOP=1 -f "%DIR%\%%F.sql" || goto :err
)
echo Database road_safety_db is ready.
goto :eof
:err
echo FAILED - see the message above.
exit /b 1
