-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 01_create_database.sql
-- Purpose : Creates the PostgreSQL database.
-- Run as  : a PostgreSQL superuser, connected to the default "postgres" DB
--           psql -U postgres -f 01_create_database.sql
-- =====================================================================

DROP DATABASE IF EXISTS road_safety_db;

CREATE DATABASE road_safety_db
    WITH ENCODING = 'UTF8'
         TEMPLATE = template0;

COMMENT ON DATABASE road_safety_db IS
    'Backend database for the Road Safety Authority Digital Permit & License Management System (PROG211 / Database Systems project)';

-- After this script, connect to the new database before running 02_*.sql:
--   \c road_safety_db
