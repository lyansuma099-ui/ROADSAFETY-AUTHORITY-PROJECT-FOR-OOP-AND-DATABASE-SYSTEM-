-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 09_transactions.sql
-- Purpose : Demonstrates transactions: BEGIN, COMMIT, ROLLBACK, SAVEPOINT.
--           ACID in practice: a license and its payment are saved TOGETHER or
--           NOT AT ALL.
-- NOTE    : Demos 1, 3 and 5 COMMIT real changes. Re-run backend/run_all.sh to
--           reset the database to its original sample data.
-- Run     : psql -U postgres -d road_safety_db -f 09_transactions.sql
--           (psql keeps going after an error; the failed transaction is then
--            closed with ROLLBACK, exactly as you would explain in the demo)
-- =====================================================================

\echo '=== DEMO 1: COMMIT - issue a license (license + payment saved together) ==='
BEGIN;
    -- driver 3 passed Theory and Practical for category A and has no category A license yet
    CALL sp_issue_license(3, 1, 2, 'Mobile Money', NULL);          -- returns the new license_id

    SELECT license_number, status, issue_date, expiry_date FROM driving_licenses WHERE driver_id = 3 AND category_id = 1;
    SELECT receipt_number, payment_type, amount, method        FROM payments        WHERE driver_id = 3 AND payment_type = 'License';
COMMIT;
\echo '--> committed: both rows are now permanent'

\echo '=== DEMO 2: ROLLBACK - undo a mistake ==='
BEGIN;
    UPDATE vehicles SET status = 'Scrapped' WHERE plate_number = (SELECT plate_number FROM vehicles WHERE vehicle_id = 1);
    SELECT vehicle_id, plate_number, status FROM vehicles WHERE vehicle_id = 1;   -- shows Scrapped inside the transaction
ROLLBACK;
SELECT vehicle_id, plate_number, status FROM vehicles WHERE vehicle_id = 1;        -- back to Active

\echo '=== DEMO 3: A FAILING transaction is rolled back completely ==='
-- Driver 4 is only 17 years old; category B needs 18. The trigger raises an error,
-- the whole transaction is aborted, so NO license and NO payment are created.
BEGIN;
    CALL sp_issue_license(4, 2, 2, 'Cash', NULL);     -- ERROR: Driver is 17 years old ...
ROLLBACK;
SELECT COUNT(*) AS licenses_for_driver_4 FROM driving_licenses WHERE driver_id = 4;       -- still 0
SELECT COUNT(*) AS payments_for_driver_4 FROM payments         WHERE driver_id = 4;       -- still 0

\echo '=== DEMO 4: SAVEPOINT - undo only part of a transaction ==='
BEGIN;
    -- Step 1: pay unpaid ticket no. 4 (this step we want to KEEP)
    CALL sp_pay_fine(4, 'Cash', 2, NULL);

    SAVEPOINT before_second_payment;
    -- Step 2: try to pay the same ticket again -> error, so we go back to the savepoint
    CALL sp_pay_fine(4, 'Cash', 2, NULL);                 -- ERROR: Ticket ... is already Paid
ROLLBACK TO SAVEPOINT before_second_payment;

    SELECT ticket_number, status, paid_at FROM fines WHERE fine_id = 4;                 -- step 1 is still there
    SELECT COUNT(*) AS payments_for_ticket_4 FROM payments WHERE fine_id = 4;          -- exactly 1
COMMIT;

\echo '=== DEMO 5: Transfer vehicle ownership + log it, all-or-nothing ==='
BEGIN;
    UPDATE vehicles SET owner_id = 3 WHERE vehicle_id = 2;
    SELECT vehicle_id, plate_number, owner_id FROM vehicles WHERE vehicle_id = 2;
    SELECT table_name, operation, record_id, changed_at FROM audit_log
    WHERE  table_name = 'vehicles' ORDER BY log_id DESC LIMIT 1;        -- trigger wrote the audit row
COMMIT;

\echo '=== DEMO 6: Renew a license - payment, history and new expiry in one step ==='
BEGIN;
    -- license 21 expires in a few days (see view v_licenses_expiring_soon)
    SELECT license_number, status, expiry_date FROM driving_licenses WHERE license_id = 21;
    CALL sp_renew_license(21, 2, 'Bank Transfer', NULL);                -- returns the new expiry date
    SELECT license_number, status, expiry_date FROM driving_licenses WHERE license_id = 21;
    SELECT * FROM license_renewals WHERE license_id = 21;
ROLLBACK;     -- rolled back here so the demo can be repeated; change to COMMIT to keep it
