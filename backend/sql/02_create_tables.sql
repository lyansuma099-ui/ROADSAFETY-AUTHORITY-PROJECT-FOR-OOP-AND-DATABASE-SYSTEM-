-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 02_create_tables.sql
-- Purpose : Tables, primary keys, foreign keys, constraints, sequences.
-- Design  : Normalised to Third Normal Form (3NF).
-- Run on  : road_safety_db      (psql -U postgres -d road_safety_db -f 02_create_tables.sql)
-- =====================================================================

-- Clean re-run support ------------------------------------------------
DROP TABLE IF EXISTS audit_log          CASCADE;
DROP TABLE IF EXISTS payments           CASCADE;
DROP TABLE IF EXISTS license_renewals   CASCADE;
DROP TABLE IF EXISTS fines              CASCADE;
DROP TABLE IF EXISTS violation_types    CASCADE;
DROP TABLE IF EXISTS inspections        CASCADE;
DROP TABLE IF EXISTS vehicle_permits    CASCADE;
DROP TABLE IF EXISTS permit_types       CASCADE;
DROP TABLE IF EXISTS vehicles           CASCADE;
DROP TABLE IF EXISTS vehicle_types      CASCADE;
DROP TABLE IF EXISTS driving_licenses   CASCADE;
DROP TABLE IF EXISTS driving_tests      CASCADE;
DROP TABLE IF EXISTS license_categories CASCADE;
DROP TABLE IF EXISTS drivers            CASCADE;
DROP TABLE IF EXISTS officers           CASCADE;
DROP TABLE IF EXISTS districts          CASCADE;

DROP SEQUENCE IF EXISTS seq_license_no, seq_permit_no, seq_receipt_no, seq_ticket_no;

-- Sequences used to build human-readable document numbers --------------
CREATE SEQUENCE seq_license_no START 1000;
CREATE SEQUENCE seq_permit_no  START 1000;
CREATE SEQUENCE seq_receipt_no START 1000;
CREATE SEQUENCE seq_ticket_no  START 1000;

-- ---------------------------------------------------------------------
-- 1. districts : lookup table (removes repeating district names)
-- ---------------------------------------------------------------------
CREATE TABLE districts (
    district_id   SERIAL       PRIMARY KEY,
    name          VARCHAR(60)  NOT NULL UNIQUE,
    region        VARCHAR(30)  NOT NULL
                  CHECK (region IN ('Western Area','North West','Northern','Southern','Eastern'))
);

-- ---------------------------------------------------------------------
-- 2. officers : RSA staff who use the system (also the login accounts)
-- ---------------------------------------------------------------------
CREATE TABLE officers (
    officer_id     SERIAL       PRIMARY KEY,
    badge_number   VARCHAR(15)  NOT NULL UNIQUE,
    full_name      VARCHAR(100) NOT NULL,
    role           VARCHAR(20)  NOT NULL
                   CHECK (role IN ('Admin','Licensing Clerk','Examiner','Inspector','Traffic Officer')),
    district_id    INT          NOT NULL REFERENCES districts(district_id),
    phone          VARCHAR(20),
    email          VARCHAR(100) UNIQUE,
    username       VARCHAR(30)  NOT NULL UNIQUE,
    password_hash  CHAR(64)     NOT NULL,           -- SHA-256 hex digest (see fn_authenticate)
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    hired_date     DATE         NOT NULL DEFAULT CURRENT_DATE
);

-- ---------------------------------------------------------------------
-- 3. drivers : citizens registered with the Authority
-- ---------------------------------------------------------------------
CREATE TABLE drivers (
    driver_id      SERIAL       PRIMARY KEY,
    national_id    VARCHAR(20)  NOT NULL UNIQUE,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    date_of_birth  DATE         NOT NULL,
    gender         CHAR(1)      NOT NULL CHECK (gender IN ('M','F')),
    phone          VARCHAR(20),
    email          VARCHAR(100),
    address        VARCHAR(150),
    district_id    INT          NOT NULL REFERENCES districts(district_id),
    registered_on  DATE         NOT NULL DEFAULT CURRENT_DATE,
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    photo          BYTEA,                       -- face photo (JPEG) taken when the driver is registered
    CONSTRAINT chk_driver_photo_size CHECK (photo IS NULL OR octet_length(photo) <= 3000000),
    CONSTRAINT chk_driver_dob CHECK (date_of_birth > DATE '1900-01-01'),
    CONSTRAINT chk_driver_email CHECK (email IS NULL OR email LIKE '%_@_%._%')
);

-- ---------------------------------------------------------------------
-- 4. license_categories : A, B, C, D, E ... with their rules and fees
-- ---------------------------------------------------------------------
CREATE TABLE license_categories (
    category_id    SERIAL        PRIMARY KEY,
    code           CHAR(1)       NOT NULL UNIQUE,
    description    VARCHAR(80)   NOT NULL,
    min_age        INT           NOT NULL CHECK (min_age BETWEEN 16 AND 30),
    validity_years INT           NOT NULL CHECK (validity_years BETWEEN 1 AND 10),
    fee            NUMERIC(12,2) NOT NULL CHECK (fee > 0)
);

-- ---------------------------------------------------------------------
-- 5. driving_tests : theory and practical test results
-- ---------------------------------------------------------------------
CREATE TABLE driving_tests (
    test_id       SERIAL      PRIMARY KEY,
    driver_id     INT         NOT NULL REFERENCES drivers(driver_id) ON DELETE CASCADE,
    category_id   INT         NOT NULL REFERENCES license_categories(category_id),
    test_type     VARCHAR(10) NOT NULL CHECK (test_type IN ('Theory','Practical')),
    test_date     DATE        NOT NULL DEFAULT CURRENT_DATE,
    score         INT         NOT NULL CHECK (score BETWEEN 0 AND 100),
    passed        BOOLEAN     GENERATED ALWAYS AS (score >= 50) STORED,   -- pass mark = 50
    examiner_id   INT         NOT NULL REFERENCES officers(officer_id)
);

-- ---------------------------------------------------------------------
-- 6. driving_licenses : licenses issued to drivers
-- ---------------------------------------------------------------------
CREATE TABLE driving_licenses (
    license_id      SERIAL      PRIMARY KEY,
    license_number  VARCHAR(20) NOT NULL UNIQUE,
    driver_id       INT         NOT NULL REFERENCES drivers(driver_id),
    category_id     INT         NOT NULL REFERENCES license_categories(category_id),
    issue_date      DATE        NOT NULL DEFAULT CURRENT_DATE,
    expiry_date     DATE        NOT NULL,
    status          VARCHAR(10) NOT NULL DEFAULT 'Active'
                    CHECK (status IN ('Active','Expired','Suspended','Revoked')),
    issued_by       INT         NOT NULL REFERENCES officers(officer_id),
    photo           BYTEA,                      -- photo (JPEG) of the license holder, printed on the license card
    CONSTRAINT chk_license_photo_size CHECK (photo IS NULL OR octet_length(photo) <= 3000000),
    CONSTRAINT chk_license_dates CHECK (expiry_date > issue_date)
);
-- A driver may hold only ONE live (Active/Suspended) license per category
CREATE UNIQUE INDEX uq_one_live_license_per_category
    ON driving_licenses (driver_id, category_id)
    WHERE status IN ('Active','Suspended');

-- ---------------------------------------------------------------------
-- 7. vehicle_types and 8. vehicles
-- ---------------------------------------------------------------------
CREATE TABLE vehicle_types (
    type_id      SERIAL       PRIMARY KEY,
    name         VARCHAR(40)  NOT NULL UNIQUE,
    description  VARCHAR(100)
);

CREATE TABLE vehicles (
    vehicle_id        SERIAL       PRIMARY KEY,
    plate_number      VARCHAR(12)  NOT NULL UNIQUE,
    chassis_number    VARCHAR(25)  NOT NULL UNIQUE,
    owner_id          INT          NOT NULL REFERENCES drivers(driver_id),
    type_id           INT          NOT NULL REFERENCES vehicle_types(type_id),
    make              VARCHAR(40)  NOT NULL,
    model             VARCHAR(40)  NOT NULL,
    manufacture_year  INT          NOT NULL CHECK (manufacture_year BETWEEN 1950 AND 2100),
    color             VARCHAR(20),
    registered_on     DATE         NOT NULL DEFAULT CURRENT_DATE,
    status            VARCHAR(10)  NOT NULL DEFAULT 'Active'
                      CHECK (status IN ('Active','Scrapped','Stolen')),
    photo             BYTEA,                    -- photo (JPEG) of the vehicle
    CONSTRAINT chk_vehicle_photo_size CHECK (photo IS NULL OR octet_length(photo) <= 3000000),
    CONSTRAINT chk_plate_format CHECK (plate_number ~ '^[A-Z]{2,3}[ -]?[0-9]{3,4}$')
);

-- ---------------------------------------------------------------------
-- 9. permit_types and 10. vehicle_permits
-- ---------------------------------------------------------------------
CREATE TABLE permit_types (
    permit_type_id   SERIAL        PRIMARY KEY,
    name             VARCHAR(40)   NOT NULL UNIQUE,
    validity_months  INT           NOT NULL CHECK (validity_months BETWEEN 1 AND 60),
    fee              NUMERIC(12,2) NOT NULL CHECK (fee > 0)
);

CREATE TABLE vehicle_permits (
    permit_id       SERIAL      PRIMARY KEY,
    permit_number   VARCHAR(20) NOT NULL UNIQUE,
    vehicle_id      INT         NOT NULL REFERENCES vehicles(vehicle_id),
    permit_type_id  INT         NOT NULL REFERENCES permit_types(permit_type_id),
    issue_date      DATE        NOT NULL DEFAULT CURRENT_DATE,
    expiry_date     DATE        NOT NULL,
    status          VARCHAR(10) NOT NULL DEFAULT 'Active'
                    CHECK (status IN ('Active','Expired','Revoked')),
    issued_by       INT         NOT NULL REFERENCES officers(officer_id),
    CONSTRAINT chk_permit_dates CHECK (expiry_date > issue_date)
);

-- ---------------------------------------------------------------------
-- 11. inspections : roadworthiness inspections of vehicles
-- ---------------------------------------------------------------------
CREATE TABLE inspections (
    inspection_id    SERIAL      PRIMARY KEY,
    vehicle_id       INT         NOT NULL REFERENCES vehicles(vehicle_id) ON DELETE CASCADE,
    inspector_id     INT         NOT NULL REFERENCES officers(officer_id),
    inspection_date  DATE        NOT NULL DEFAULT CURRENT_DATE,
    result           VARCHAR(12) NOT NULL CHECK (result IN ('Pass','Fail','Conditional')),
    odometer_km      INT         CHECK (odometer_km >= 0),
    remarks          VARCHAR(200)
);

-- ---------------------------------------------------------------------
-- 12. violation_types and 13. fines
-- ---------------------------------------------------------------------
CREATE TABLE violation_types (
    violation_id    SERIAL        PRIMARY KEY,
    code            VARCHAR(10)   NOT NULL UNIQUE,
    description     VARCHAR(120)  NOT NULL,
    fine_amount     NUMERIC(12,2) NOT NULL CHECK (fine_amount > 0),
    demerit_points  INT           NOT NULL CHECK (demerit_points BETWEEN 0 AND 12)
);

CREATE TABLE fines (
    fine_id         SERIAL        PRIMARY KEY,
    ticket_number   VARCHAR(20)   NOT NULL UNIQUE,
    driver_id       INT           NOT NULL REFERENCES drivers(driver_id),
    vehicle_id      INT           NOT NULL REFERENCES vehicles(vehicle_id),
    violation_id    INT           NOT NULL REFERENCES violation_types(violation_id),
    officer_id      INT           NOT NULL REFERENCES officers(officer_id),
    issued_at       TIMESTAMP     NOT NULL DEFAULT NOW(),
    location        VARCHAR(100),
    -- amount / points are copied from violation_types when the ticket is
    -- written (historical snapshot: later tariff changes must not alter old tickets)
    amount          NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    demerit_points  INT           NOT NULL CHECK (demerit_points BETWEEN 0 AND 12),
    due_date        DATE          NOT NULL,
    status          VARCHAR(10)   NOT NULL DEFAULT 'Unpaid'
                    CHECK (status IN ('Unpaid','Paid','Overdue','Cancelled')),
    paid_at         TIMESTAMP,
    CONSTRAINT chk_paid_consistency CHECK ((status = 'Paid') = (paid_at IS NOT NULL))
);

-- ---------------------------------------------------------------------
-- 14. payments : every payment made to the Authority (immutable ledger)
-- ---------------------------------------------------------------------
CREATE TABLE payments (
    payment_id      SERIAL        PRIMARY KEY,
    receipt_number  VARCHAR(20)   NOT NULL UNIQUE,
    driver_id       INT           NOT NULL REFERENCES drivers(driver_id),
    payment_type    VARCHAR(20)   NOT NULL
                    CHECK (payment_type IN ('License','License Renewal','Vehicle Permit','Fine')),
    license_id      INT           REFERENCES driving_licenses(license_id),
    permit_id       INT           REFERENCES vehicle_permits(permit_id),
    fine_id         INT           REFERENCES fines(fine_id),
    amount          NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    method          VARCHAR(15)   NOT NULL
                    CHECK (method IN ('Cash','Mobile Money','Bank Transfer','Card')),
    paid_at         TIMESTAMP     NOT NULL DEFAULT NOW(),
    received_by     INT           NOT NULL REFERENCES officers(officer_id),
    -- exactly ONE target per payment, and it must match the payment type
    CONSTRAINT chk_payment_target CHECK (
        num_nonnulls(license_id, permit_id, fine_id) = 1 AND
        ((payment_type IN ('License','License Renewal') AND license_id IS NOT NULL) OR
         (payment_type = 'Vehicle Permit'               AND permit_id  IS NOT NULL) OR
         (payment_type = 'Fine'                         AND fine_id    IS NOT NULL))
    )
);

-- ---------------------------------------------------------------------
-- 15. license_renewals : history of every renewal
-- ---------------------------------------------------------------------
CREATE TABLE license_renewals (
    renewal_id       SERIAL      PRIMARY KEY,
    license_id       INT         NOT NULL REFERENCES driving_licenses(license_id),
    previous_expiry  DATE        NOT NULL,
    new_expiry       DATE        NOT NULL,
    renewed_on       DATE        NOT NULL DEFAULT CURRENT_DATE,
    renewed_by       INT         NOT NULL REFERENCES officers(officer_id),
    payment_id       INT         NOT NULL UNIQUE REFERENCES payments(payment_id),
    CONSTRAINT chk_renewal_dates CHECK (new_expiry > previous_expiry)
);

-- ---------------------------------------------------------------------
-- 16. audit_log : filled automatically by triggers
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
    log_id      BIGSERIAL    PRIMARY KEY,
    table_name  VARCHAR(40)  NOT NULL,
    operation   VARCHAR(10)  NOT NULL,
    record_id   INT,
    changed_by  VARCHAR(60)  NOT NULL DEFAULT CURRENT_USER,
    changed_at  TIMESTAMP    NOT NULL DEFAULT NOW(),
    old_data    JSONB,
    new_data    JSONB
);
