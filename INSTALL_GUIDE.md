# Install and Run Guide - Road Safety Authority System

You need: **Python 3.10-3.12**, **PostgreSQL 16**, and this project folder (unzipped).

## 1. Install Python
- Windows: download from https://www.python.org/downloads/ . On the first screen tick **"Add python.exe to PATH"**, then Install Now.
- Ubuntu/Debian: `sudo apt install python3 python3-venv python3-pip`
- macOS: `brew install python@3.12`
- Check: `python --version` (Windows) or `python3 --version`.

## 2. Install PostgreSQL 16
- Windows: download the installer from https://www.postgresql.org/download/windows/ . Keep all components (PostgreSQL Server, pgAdmin, Command Line Tools). **Write down the password you set for user `postgres`.** Keep port **5432**.
  Add `C:\Program Files\PostgreSQL\16\bin` to PATH (Start > "Environment Variables" > Path > New). Open a NEW terminal and check `psql --version`.
- Ubuntu/Debian: `sudo apt install postgresql postgresql-contrib`
- macOS: `brew install postgresql@16 && brew services start postgresql@16`

## 3. Unzip the project
Extract `RoadSafetyAuthority_Project.zip` to a path **without spaces**, e.g. `C:\Projects\RoadSafetyAuthority_Project`.

## 4. Build the database (back end)
**Windows (Command Prompt):**
```
cd C:\Projects\RoadSafetyAuthority_Project\backend
set PGPASSWORD=your_postgres_password
run_all.bat postgres
```
**Linux/macOS:**
```
cd RoadSafetyAuthority_Project/backend
chmod +x run_all.sh
PGPASSWORD=your_postgres_password ./run_all.sh postgres localhost
```
Success = the script finishes after loading sample data, creating views, indexes, functions and triggers, with no ERROR lines.

**If the script fails - use pgAdmin instead:**
1. Open pgAdmin, connect to the server, right-click Databases > Create > Database named `road_safety_db`.
2. Right-click `road_safety_db` > Query Tool. Open and run (F5), in this order: `02_create_tables.sql`, `03_sample_data.sql`, `04_views.sql`, `05_indexes.sql`, `06_functions_procedures.sql`, `07_triggers.sql`.
3. Optional demos: `08_queries.sql`, `09_transactions.sql`, `10_testing.sql` (59 tests).

## 5. Set up the front end
**Windows:**
```
cd C:\Projects\RoadSafetyAuthority_Project\frontend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
set RSA_DB_PASSWORD=your_postgres_password
python main.py
```
PowerShell: use `$env:RSA_DB_PASSWORD="your_postgres_password"` and `venv\Scripts\Activate.ps1`.

**Linux/macOS:**
```
cd frontend
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
export RSA_DB_PASSWORD=your_postgres_password
python main.py
```
Other settings (optional environment variables): `RSA_DB_HOST`, `RSA_DB_PORT`, `RSA_DB_NAME`, `RSA_DB_USER`.

## 6. Log in
Username `admin`, password `admin@2026`. Other accounts use `<username>@2026`: `clerk.fatmata`, `examiner.sorie`, `inspector.alusine`, `traffic.abdul`.

## 7. Run the tests
```
cd frontend
python -m unittest tests.test_models -v
python -m unittest tests.test_database -v
```
`test_database` changes data: rebuild the database (step 4) afterwards.
Back-end tests: run `backend/sql/10_testing.sql` (expected 59 of 59 PASS).

## 8. Troubleshooting
| Problem | Fix |
|---|---|
| `psql` is not recognised | Add PostgreSQL `bin` folder to PATH, open a new terminal |
| password authentication failed | Wrong postgres password; set `PGPASSWORD` / `RSA_DB_PASSWORD` again |
| database is being accessed by other users | Close pgAdmin and the application, then rebuild |
| `pip install` fails for PyQt6 or psycopg2 | Use Python 3.10-3.12 and upgrade pip: `python -m pip install --upgrade pip` |
| Login window says cannot connect | PostgreSQL service not running (Windows: Services > postgresql-x64-16 > Start) |

## 9. Submitting on GitHub
1. Create a repository on github.com. Add your lecturers: Settings > Collaborators.
2. In the project folder: `git init`, `git add .`, `git commit -m "RSA project"`, `git branch -M main`, `git remote add origin <URL>`, `git push -u origin main`.
3. Never commit passwords. Put the repository URL on both report cover pages.
4. Ask your lecturers whether one repository (OOP) and another with backend + README (Database) is wanted.

## Easy way (Windows): double-click files
1. Install PostgreSQL 16 (remember the password) and Python.
2. Unzip the project, then double-click `1_SETUP_DATABASE.bat` (once) and `2_START_APP.bat` (every time).

## Photos (drivers, vehicles, licenses)
- New drivers, vehicles and licenses **must** have a photo. In the form press **Take photo** (webcam) or **Choose file** (any .jpg/.png).
- The first time Windows may ask: "Allow desktop apps to access your camera" - turn it ON (Settings > Privacy > Camera).
- No camera on the computer? Use **Choose file**; the program works without a camera.
- On the Licenses tab, choosing a driver loads that driver's registration photo automatically. **View license card** shows the photo with the license details.
- Reports > **Records without a photo** lists the old sample records that still have no photo.
- The database changed (photo columns). `RUN_EVERYTHING.bat` detects an old database and rebuilds it by itself the first time.
