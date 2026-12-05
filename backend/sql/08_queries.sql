-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 08_queries.sql
-- Purpose : SQL queries used in the project and for the live presentation.
--           Run one query at a time in psql / pgAdmin and explain the result.
--   Section A  Basic retrieval        Section D  Reports using views
--   Section B  Joins                  Section E  Advanced (CTE, window)
--   Section C  Aggregation            Section F  CRUD (rolled back)
-- =====================================================================

-- =============================== A. BASIC RETRIEVAL ===================

-- A1. All drivers from the Western Area, sorted by name
SELECT d.driver_id, d.first_name, d.last_name, d.phone, dist.name AS district
FROM   drivers d
JOIN   districts dist ON dist.district_id = d.district_id
WHERE  dist.region = 'Western Area'
ORDER  BY d.last_name, d.first_name;

-- A2. Search a driver by (part of a) name, case-insensitive
SELECT driver_id, first_name, last_name, national_id
FROM   drivers
WHERE  lower(last_name) LIKE '%ka%' OR lower(first_name) LIKE '%ka%';

-- A3. Drivers born before 1990 who are still active
SELECT first_name, last_name, date_of_birth, fn_driver_age(date_of_birth) AS age
FROM   drivers
WHERE  date_of_birth < DATE '1990-01-01' AND is_active
ORDER  BY date_of_birth;

-- A4. Vehicles older than 15 years
SELECT plate_number, make, model, manufacture_year,
       EXTRACT(YEAR FROM CURRENT_DATE)::INT - manufacture_year AS age_years
FROM   vehicles
WHERE  EXTRACT(YEAR FROM CURRENT_DATE)::INT - manufacture_year > 15
ORDER  BY age_years DESC;

-- A5. The five most expensive violations
SELECT code, description, fine_amount, demerit_points
FROM   violation_types
ORDER  BY fine_amount DESC
LIMIT  5;

-- =============================== B. JOINS =============================

-- B1. Every license with holder, category and issuing officer
SELECT l.license_number, d.first_name || ' ' || d.last_name AS holder,
       c.code AS category, l.issue_date, l.expiry_date, l.status, o.full_name AS issued_by
FROM   driving_licenses l
JOIN   drivers d            ON d.driver_id   = l.driver_id
JOIN   license_categories c ON c.category_id = l.category_id
JOIN   officers o           ON o.officer_id  = l.issued_by
ORDER  BY l.expiry_date;

-- B2. Drivers who own NO vehicle (LEFT JOIN + IS NULL)
SELECT d.driver_id, d.first_name, d.last_name
FROM   drivers d
LEFT   JOIN vehicles v ON v.owner_id = d.driver_id
WHERE  v.vehicle_id IS NULL
ORDER  BY d.driver_id;

-- B3. Drivers who have NO license at all
SELECT d.driver_id, d.first_name, d.last_name, fn_driver_age(d.date_of_birth) AS age
FROM   drivers d
WHERE  NOT EXISTS (SELECT 1 FROM driving_licenses l WHERE l.driver_id = d.driver_id)
ORDER  BY d.driver_id;

-- B4. Vehicles with their current (latest) Road Worthiness Certificate
SELECT v.plate_number, v.make, v.model, p.permit_number, p.expiry_date, p.status
FROM   vehicles v
LEFT   JOIN vehicle_permits p
       ON p.vehicle_id = v.vehicle_id
      AND p.permit_type_id = (SELECT permit_type_id FROM permit_types WHERE name = 'Road Worthiness Certificate')
ORDER  BY v.plate_number;

-- B5. Full payment ledger for one driver (change the id)
SELECT receipt_number, payment_type, reference, amount, method, paid_at
FROM   v_payment_details
WHERE  driver_name = (SELECT first_name || ' ' || last_name FROM drivers WHERE driver_id = 7)
ORDER  BY paid_at;

-- =============================== C. AGGREGATION =======================

-- C1. Number of licenses per category
SELECT c.code, c.description, COUNT(l.license_id) AS licenses
FROM   license_categories c
LEFT   JOIN driving_licenses l ON l.category_id = c.category_id
GROUP  BY c.code, c.description
ORDER  BY c.code;

-- C2. Number of licenses by status
SELECT status, COUNT(*) AS total FROM driving_licenses GROUP BY status ORDER BY total DESC;

-- C3. Total money collected per payment type
SELECT payment_type, COUNT(*) AS payments, SUM(amount) AS total, ROUND(AVG(amount),2) AS average
FROM   payments
GROUP  BY payment_type
ORDER  BY total DESC;

-- C4. Districts with more than 2 registered drivers (HAVING)
SELECT dist.name, COUNT(*) AS drivers
FROM   drivers d JOIN districts dist ON dist.district_id = d.district_id
GROUP  BY dist.name
HAVING COUNT(*) > 2
ORDER  BY drivers DESC;

-- C5. Most frequent violations
SELECT vt.code, vt.description, COUNT(*) AS times_issued, SUM(f.amount) AS total_fined
FROM   fines f JOIN violation_types vt ON vt.violation_id = f.violation_id
GROUP  BY vt.code, vt.description
ORDER  BY times_issued DESC, total_fined DESC;

-- C6. Pass rate of driving tests by test type
SELECT test_type, COUNT(*) AS taken, COUNT(*) FILTER (WHERE passed) AS passed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE passed) / COUNT(*), 1) AS pass_rate_pct
FROM   driving_tests
GROUP  BY test_type;

-- =============================== D. REPORTS USING VIEWS ===============

SELECT * FROM v_dashboard_summary;                       -- D1. headline numbers
SELECT * FROM v_licenses_expiring_soon;                  -- D2. licenses to renew in 30 days
SELECT * FROM v_unpaid_fines ORDER BY days_overdue DESC; -- D3. fines still owed
SELECT * FROM v_driver_demerit_summary WHERE demerit_points > 0 ORDER BY demerit_points DESC;  -- D4
SELECT * FROM v_monthly_revenue LIMIT 12;                -- D5. revenue per month
SELECT * FROM v_officer_activity ORDER BY full_name;     -- D6. workload per officer
SELECT * FROM fn_revenue_report(CURRENT_DATE - 365, CURRENT_DATE);   -- D7. function: last 12 months
SELECT * FROM fn_driver_summary(7);                      -- D8. function: one driver's profile

-- =============================== E. ADVANCED ==========================

-- E1. Subquery: drivers whose total unpaid fines exceed the average unpaid amount
SELECT driver_name, SUM(amount) AS owed
FROM   v_fine_details
WHERE  status IN ('Unpaid','Overdue')
GROUP  BY driver_name
HAVING SUM(amount) > (SELECT AVG(amount) FROM fines WHERE status IN ('Unpaid','Overdue'))
ORDER  BY owed DESC;

-- E2. CTE: drivers who hold a valid license BUT have unpaid fines
WITH valid_holders AS (
    SELECT DISTINCT driver_id FROM driving_licenses
    WHERE  status = 'Active' AND expiry_date >= CURRENT_DATE
), debtors AS (
    SELECT driver_id, SUM(amount) AS owed FROM fines
    WHERE  status IN ('Unpaid','Overdue') GROUP BY driver_id
)
SELECT d.first_name || ' ' || d.last_name AS driver, db.owed
FROM   debtors db
JOIN   valid_holders vh ON vh.driver_id = db.driver_id
JOIN   drivers d        ON d.driver_id  = db.driver_id
ORDER  BY db.owed DESC;

-- E3. Window function: rank drivers by demerit points
SELECT driver_name, demerit_points,
       RANK() OVER (ORDER BY demerit_points DESC) AS rank
FROM   v_driver_demerit_summary
WHERE  demerit_points > 0;

-- E4. Window function: running total of revenue by month
SELECT month, SUM(total_amount) AS month_total,
       SUM(SUM(total_amount)) OVER (ORDER BY month) AS running_total
FROM   v_monthly_revenue
GROUP  BY month
ORDER  BY month;

-- E5. CASE: classify licenses by time left
SELECT license_number, driver_name, expiry_date,
       CASE WHEN status <> 'Active'     THEN status
            WHEN days_to_expiry < 0     THEN 'Expired'
            WHEN days_to_expiry <= 30   THEN 'Renew now'
            WHEN days_to_expiry <= 180  THEN 'Renew soon'
            ELSE 'OK' END AS advice
FROM   v_license_details
ORDER  BY days_to_expiry;

-- E6. UNION: one list of everything that expires in the next 60 days
SELECT 'License' AS item, license_number AS reference, expiry_date
FROM   driving_licenses WHERE status = 'Active' AND expiry_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 60
UNION ALL
SELECT 'Permit', permit_number, expiry_date
FROM   vehicle_permits  WHERE status = 'Active' AND expiry_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 60
ORDER  BY expiry_date;

-- E7. Which officers issued the most fines, and what share of all fines is that?
SELECT o.full_name, COUNT(*) AS fines_issued,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_pct
FROM   fines f JOIN officers o ON o.officer_id = f.officer_id
GROUP  BY o.full_name
ORDER  BY fines_issued DESC;

-- E8. Vehicles that have FAILED their latest inspection and have no valid certificate
SELECT plate_number, make, model, last_inspection_date, last_inspection_result
FROM   v_vehicle_details v
WHERE  last_inspection_result = 'Fail'
  AND  NOT EXISTS (SELECT 1 FROM vehicle_permits p
                   WHERE p.vehicle_id = v.vehicle_id AND p.status = 'Active' AND p.expiry_date >= CURRENT_DATE);

-- =============================== F. CRUD (rolled back) ================
-- Everything between BEGIN and ROLLBACK is undone, so the data stays unchanged.
BEGIN;

-- CREATE
INSERT INTO drivers (national_id, first_name, last_name, date_of_birth, gender, phone, email, address, district_id)
VALUES ('SL-99999999', 'test', 'DRIVER', DATE '2000-05-17', 'M', '+23277000000', 'Test.Driver@Example.sl', '1 Test Street', 1);

-- READ  (note: the trigger cleaned the name to "Test Driver" and the e-mail to lower case)
SELECT driver_id, first_name, last_name, email FROM drivers WHERE national_id = 'SL-99999999';

-- UPDATE
UPDATE drivers SET phone = '+23278111111', address = '2 New Road' WHERE national_id = 'SL-99999999';

-- DELETE
DELETE FROM drivers WHERE national_id = 'SL-99999999';

ROLLBACK;
