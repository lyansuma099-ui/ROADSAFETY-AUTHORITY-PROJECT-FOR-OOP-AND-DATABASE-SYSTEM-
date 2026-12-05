# Road Safety Authority - Digital Permit & License Management System

Group project for **OOP 1** (front end, Python / PyQt6) and **Database Systems** (back end, PostgreSQL).
Domain: **Government** - a licensing authority that issues driving licenses and vehicle permits,
records traffic fines, and collects payments.

```
RoadSafetyAuthority_Project/
├── README.md                  <- this file
├── LICENSE                    <- MIT (replace the copyright line with your group name)
├── backend/                   <- DATABASE SYSTEM (PostgreSQL)
│   ├── run_all.sh / run_all.bat   builds the whole database in one command
│   ├── sql/
│   │   ├── 01_create_database.sql
│   │   ├── 02_create_tables.sql        16 tables, keys, constraints (3NF)
│   │   ├── 03_sample_data.sql          realistic fictional data
│   │   ├── 04_views.sql                13 views
│   │   ├── 05_indexes.sql              performance indexes
│   │   ├── 06_functions_procedures.sql 7 functions + 5 procedures
│   │   ├── 07_triggers.sql             12 business-rule triggers
│   │   ├── 08_queries.sql              queries for the presentation
│   │   ├── 09_transactions.sql         BEGIN / COMMIT / ROLLBACK / SAVEPOINT demos
│   │   └── 10_testing.sql              59 automated tests (PASS/FAIL table)
│   └── docs/                  ER diagram (physical_model.png), test results, screenshots/
├── frontend/                  <- OOP SYSTEM (Python + PyQt6 + psycopg2)
│   ├── main.py                start the application
│   ├── config.py              DB settings (read from environment variables)
│   ├── models/                the OOP classes (abstract base, inheritance, encapsulation)
│   ├── services/              in-memory registry (data structures), login session
│   ├── database/              psycopg2 connection + repositories (all SQL for the app)
│   ├── gui/                   PyQt6 windows, tabs, forms
│   └── tests/                 unit tests + database integration tests
└── docs/                      Explanation document + the two lecturer reports (OOP1, Database Systems)
```

## 1. Requirements
* Python 3.10+ ; PostgreSQL 14+ (16 tested)
* `pip install -r frontend/requirements.txt`  (PyQt6, psycopg2-binary)

## 2. Build the database
```bash
cd backend
./run_all.sh postgres            # Linux / macOS  (user = postgres)
run_all.bat postgres             # Windows (psql must be in PATH)
```
This creates `road_safety_db` with all tables, sample data, views, indexes, functions, procedures and triggers.
Run it again at any time to **reset** the database to the original sample data.

Optional demos / tests (run inside `psql -U postgres -d road_safety_db`):
```
\i sql/08_queries.sql        \i sql/09_transactions.sql        \i sql/10_testing.sql
```

## 3. Run the application
```bash
cd frontend
export RSA_DB_PASSWORD=your_postgres_password      # Windows PowerShell:  $env:RSA_DB_PASSWORD="..."
# optional: RSA_DB_HOST (localhost)  RSA_DB_PORT (5432)  RSA_DB_NAME (road_safety_db)  RSA_DB_USER (postgres)
python main.py
```

### Demo accounts (password = `<username>@2026`)
| Username | Role | Can use |
|---|---|---|
| `admin` | Admin | everything, including Officers and audit trail |
| `clerk.fatmata` | Licensing Clerk | drivers, vehicles, licenses, permits (read-only: payments, fines) |
| `examiner.sorie` | Examiner | driving tests |
| `inspector.alusine` | Inspector | vehicle inspections |
| `traffic.abdul` | Traffic Officer | traffic fines |

## 4. Tests
```bash
cd frontend
python -m unittest tests.test_models -v        # OOP layer, no database needed
python -m unittest tests.test_database -v      # needs the database (changes data -> rebuild afterwards)
```

## 5. Business rules enforced by the database (triggers)
Driver must be 16+ · license needs minimum age **and** passed Theory + Practical tests · only one live license per
category · Road Worthiness Certificate needs a passed inspection in the last 90 days · no permit for stolen/scrapped
vehicles · fine amount/points/due date/ticket number filled automatically · **12 demerit points = all licenses suspended**
· paid fines are locked · revoked licenses can never return · payment must equal the tariff · payments can never be
edited or deleted · only the right role may record tests / inspections / fines · every change is written to `audit_log`.

## 6. Digital Public Goods (DPG) checklist
| Standard | How the project meets it |
|---|---|
| Open licence | MIT licence in `LICENSE` |
| Documentation | This README, the Word document in `docs/`, comments in every SQL/Python file |
| Platform independence | Python + PostgreSQL only (open source, runs on Windows, Linux, macOS) |
| Privacy & security | No passwords in code (environment variables); passwords stored only as hashes; parameterised SQL (no SQL injection); role-based access; full audit trail |
| Do no harm | Sample data is entirely fictional; payments are an immutable ledger; every sanction (suspension) follows a published rule |
| Reuse | Standard SQL scripts and a layered design so another authority can adapt the tariffs and categories |

## 7. Known limitations
* Passwords use salted SHA-256 for simplicity; a production system should use `pgcrypto` (bcrypt) or an identity provider.
* One shared database connection (fine for a desktop demo, not for many simultaneous users).

## Photo identification
Drivers, vehicles and licenses carry a photo (`photo BYTEA`, JPEG up to 480 px, max 3 MB). The forms have **Take photo** (webcam, PyQt6 QtMultimedia) and **Choose file**; a new record cannot be saved without one. A license takes the holder's registration photo automatically; **View license card** shows the photo next to the license details. Reports > *Records without a photo* lists records still missing one. The audit log never stores photos.
