-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 10_testing.sql
-- Purpose : Automated database tests (constraints, triggers, procedures,
--           functions, views). Prints a PASS / FAIL table at the end.
-- Safe    : the whole script runs inside one transaction that is ROLLED BACK,
--           so the database is unchanged afterwards.
-- Run on a freshly built database (backend/run_all.sh):
--           psql -U postgres -d road_safety_db -f 10_testing.sql
-- =====================================================================
\set QUIET on
BEGIN;

CREATE TEMP TABLE test_results (
    test_no     INT,
    category    TEXT,
    description TEXT,
    expected    TEXT,
    actual      TEXT,
    result      TEXT
);

-- Helper 1: the statement MUST fail with an error message containing p_fragment
CREATE FUNCTION pg_temp.expect_error(p_no INT, p_cat TEXT, p_desc TEXT, p_sql TEXT, p_fragment TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        INSERT INTO test_results VALUES (p_no, p_cat, p_desc, 'error: ' || p_fragment, 'no error raised', 'FAIL');
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO test_results VALUES (p_no, p_cat, p_desc, 'error: ' || p_fragment, left(SQLERRM, 70),
            CASE WHEN position(lower(p_fragment) IN lower(SQLERRM)) > 0 THEN 'PASS' ELSE 'FAIL' END);
    END;
END $$;

-- Helper 2: the statement MUST succeed
CREATE FUNCTION pg_temp.expect_ok(p_no INT, p_cat TEXT, p_desc TEXT, p_sql TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        INSERT INTO test_results VALUES (p_no, p_cat, p_desc, 'success', 'success', 'PASS');
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO test_results VALUES (p_no, p_cat, p_desc, 'success', left(SQLERRM, 70), 'FAIL');
    END;
END $$;

-- Helper 3: a query returning ONE value that must equal p_expected
CREATE FUNCTION pg_temp.expect_value(p_no INT, p_cat TEXT, p_desc TEXT, p_sql TEXT, p_expected TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE v TEXT;
BEGIN
    BEGIN
        EXECUTE p_sql INTO v;
        INSERT INTO test_results VALUES (p_no, p_cat, p_desc, p_expected, v,
            CASE WHEN v IS NOT DISTINCT FROM p_expected THEN 'PASS' ELSE 'FAIL' END);
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO test_results VALUES (p_no, p_cat, p_desc, p_expected, left(SQLERRM, 70), 'FAIL');
    END;
END $$;

-- ============================ CONSTRAINTS ============================
SELECT pg_temp.expect_error(1,'Constraint','Duplicate national ID is rejected',
  $q$INSERT INTO drivers(national_id,first_name,last_name,date_of_birth,gender,district_id)
     SELECT national_id,'A','B',DATE '1990-01-01','M',1 FROM drivers WHERE driver_id=1$q$, 'duplicate key');

SELECT pg_temp.expect_error(2,'Constraint','Invalid gender value is rejected',
  $q$INSERT INTO drivers(national_id,first_name,last_name,date_of_birth,gender,district_id)
     VALUES ('SL-T-0002','A','B',DATE '1990-01-01','X',1)$q$, 'drivers_gender_check');

SELECT pg_temp.expect_error(3,'Constraint','Invalid plate format is rejected',
  $q$INSERT INTO vehicles(plate_number,chassis_number,owner_id,type_id,make,model,manufacture_year)
     VALUES ('12-ABC','CH-TEST-0003',1,1,'Toyota','Corolla',2020)$q$, 'chk_plate_format');

SELECT pg_temp.expect_error(4,'Constraint','Test score above 100 is rejected',
  $q$INSERT INTO driving_tests(driver_id,category_id,test_type,score,examiner_id) VALUES (1,1,'Theory',101,5)$q$, 'driving_tests_score_check');

SELECT pg_temp.expect_error(5,'Constraint','Foreign key: vehicle owner must exist',
  $q$INSERT INTO vehicles(plate_number,chassis_number,owner_id,type_id,make,model,manufacture_year)
     VALUES ('ZZZ 0005','CH-TEST-0005',9999,1,'Toyota','Corolla',2020)$q$, 'foreign key');

SELECT pg_temp.expect_error(6,'Constraint','License expiry must be after issue date',
  $q$INSERT INTO driving_licenses(license_number,driver_id,category_id,issue_date,expiry_date,issued_by)
     VALUES ('DL-T-0006',3,1,CURRENT_DATE,CURRENT_DATE-1,2)$q$, 'chk_license_dates');

SELECT pg_temp.expect_error(7,'Constraint','A payment cannot point at two targets',
  $q$INSERT INTO payments(receipt_number,driver_id,payment_type,license_id,permit_id,amount,method,received_by)
     VALUES ('RCT-T-0007',5,'License',1,1,300,'Cash',2)$q$, 'chk_payment_target');

SELECT pg_temp.expect_error(8,'Constraint','Only one live license per driver and category',
  $q$INSERT INTO driving_licenses(license_number,driver_id,category_id,issue_date,expiry_date,issued_by)
     VALUES ('DL-T-0008',5,2,CURRENT_DATE,CURRENT_DATE+365,2)$q$, 'uq_one_live_license_per_category');

-- ============================ TRIGGERS ===============================
SELECT pg_temp.expect_error(9,'Trigger','Driver younger than 16 is rejected',
  $q$INSERT INTO drivers(national_id,first_name,last_name,date_of_birth,gender,district_id)
     VALUES ('SL-T-0009','Kid','Young',CURRENT_DATE - 365*12,'M',1)$q$, 'at least 16');

SELECT pg_temp.expect_ok(10,'Trigger','Insert driver with messy name/e-mail',
  $q$INSERT INTO drivers(national_id,first_name,last_name,date_of_birth,gender,email,district_id)
     VALUES ('SL-T-0010','  jOHN ','mAcAuLeY',DATE '1991-03-04','M','John@Example.SL',1)$q$);
SELECT pg_temp.expect_value(11,'Trigger','Name is converted to "John Macauley"',
  $q$SELECT first_name || ' ' || last_name FROM drivers WHERE national_id='SL-T-0010'$q$, 'John Macauley');
SELECT pg_temp.expect_value(12,'Trigger','E-mail is converted to lower case',
  $q$SELECT email FROM drivers WHERE national_id='SL-T-0010'$q$, 'john@example.sl');

SELECT pg_temp.expect_ok(13,'Trigger','Insert vehicle with lower-case plate',
  $q$INSERT INTO vehicles(plate_number,chassis_number,owner_id,type_id,make,model,manufacture_year)
     VALUES ('qwe 4321','ch-test-0013',1,3,'Toyota','Corolla',2018)$q$);
SELECT pg_temp.expect_value(14,'Trigger','Plate is converted to upper case',
  $q$SELECT plate_number FROM vehicles WHERE chassis_number='CH-TEST-0013'$q$, 'QWE 4321');

SELECT pg_temp.expect_error(15,'Trigger','License refused: driver too young for category B',
  $q$CALL sp_issue_license(4,2,2,'Cash',NULL)$q$, 'requires at least 18');

SELECT pg_temp.expect_error(16,'Trigger','License refused: Practical test not passed',
  $q$CALL sp_issue_license(3,2,2,'Cash',NULL)$q$, 'Practical test');

SELECT pg_temp.expect_error(17,'Trigger','License refused: no Theory test at all',
  $q$CALL sp_issue_license(30,1,2,'Cash',NULL)$q$, 'Theory test');

-- CALL cannot take a sub-query, so the vehicle id is looked up first and passed in
DO $$
DECLARE v_id INT;
BEGIN
    SELECT vehicle_id INTO v_id FROM vehicles WHERE chassis_number = 'CH-TEST-0013';
    PERFORM pg_temp.expect_error(18,'Trigger','Road Worthiness refused without a recent passed inspection',
        format('CALL sp_issue_vehicle_permit(%s,1,2,''Cash'',NULL)', v_id), 'no passed inspection');
END $$;

SELECT pg_temp.expect_error(19,'Trigger','Permit refused for a STOLEN vehicle',
  $q$CALL sp_issue_vehicle_permit(6,3,2,'Cash',NULL)$q$, 'Stolen');

SELECT pg_temp.expect_ok(20,'Trigger','Fine inserted WITHOUT amount, points, due date, ticket number',
  $q$INSERT INTO fines(driver_id,vehicle_id,violation_id,officer_id,location)
     VALUES (5,(SELECT vehicle_id FROM vehicles WHERE owner_id=5 LIMIT 1),11,9,'Test junction')$q$);
SELECT pg_temp.expect_value(21,'Trigger','Fine amount copied from tariff (illegal parking = 100)',
  $q$SELECT amount::INT FROM fines WHERE location='Test junction'$q$, '100');
SELECT pg_temp.expect_value(22,'Trigger','Ticket number generated automatically',
  $q$SELECT (ticket_number LIKE 'TKT-%')::TEXT FROM fines WHERE location='Test junction'$q$, 'true');

SELECT pg_temp.expect_value(23,'Trigger','Driver 7 starts with 10 demerit points',
  $q$SELECT fn_demerit_points(7)::TEXT$q$, '10');
SELECT pg_temp.expect_ok(24,'Trigger','Issue dangerous-driving fine (6 pts) to driver 7',
  $q$INSERT INTO fines(driver_id,vehicle_id,violation_id,officer_id,location) VALUES (7,1,12,9,'Auto-suspend test')$q$);
SELECT pg_temp.expect_value(25,'Trigger','Driver 7 license is SUSPENDED automatically (16 >= 12 points)',
  $q$SELECT status FROM driving_licenses WHERE license_id=3$q$, 'Suspended');

SELECT pg_temp.expect_error(26,'Trigger','Paid fine is locked against changes',
  $q$UPDATE fines SET location='hacked' WHERE status='Paid'$q$, 'already paid');

SELECT pg_temp.expect_error(27,'Trigger','Revoked license can never be reactivated',
  $q$UPDATE driving_licenses SET status='Active' WHERE status='Revoked'$q$, 'revoked');

SELECT pg_temp.expect_ok(28,'Trigger','Try to mark an expired license Active',
  $q$UPDATE driving_licenses SET status='Active' WHERE license_id=22$q$);
SELECT pg_temp.expect_value(29,'Trigger','... status is corrected back to Expired',
  $q$SELECT status FROM driving_licenses WHERE license_id=22$q$, 'Expired');

SELECT pg_temp.expect_error(30,'Trigger','Payment with the wrong amount is rejected',
  $q$INSERT INTO payments(receipt_number,driver_id,payment_type,license_id,amount,method,received_by)
     VALUES ('RCT-T-0030',5,'License',1,1.00,'Cash',2)$q$, 'Incorrect amount');

SELECT pg_temp.expect_error(31,'Trigger','Payments cannot be updated',
  $q$UPDATE payments SET amount = 1 WHERE payment_id = 1$q$, 'permanent ledger');
SELECT pg_temp.expect_error(32,'Trigger','Payments cannot be deleted',
  $q$DELETE FROM payments WHERE payment_id = 1$q$, 'permanent ledger');

SELECT pg_temp.expect_error(33,'Trigger','An Examiner cannot issue fines (role check)',
  $q$INSERT INTO fines(driver_id,vehicle_id,violation_id,officer_id) VALUES (5,1,11,5)$q$, 'not allowed');
SELECT pg_temp.expect_error(34,'Trigger','A Licensing Clerk cannot record inspections (role check)',
  $q$INSERT INTO inspections(vehicle_id,inspector_id,result) VALUES (1,2,'Pass')$q$, 'not allowed');

SELECT pg_temp.expect_ok(35,'Trigger','Update a driver phone number',
  $q$UPDATE drivers SET phone='+23277999999' WHERE driver_id=1$q$);
SELECT pg_temp.expect_value(36,'Trigger','Audit log recorded the UPDATE',
  $q$SELECT COUNT(*)::TEXT FROM audit_log WHERE table_name='drivers' AND operation='UPDATE' AND record_id=1$q$, '1');

-- ============================ PROCEDURES =============================
SELECT pg_temp.expect_ok(37,'Procedure','sp_issue_license: driver 3, category A',
  $q$CALL sp_issue_license(3,1,2,'Mobile Money',NULL)$q$);
SELECT pg_temp.expect_value(38,'Procedure','... license row created',
  $q$SELECT COUNT(*)::TEXT FROM driving_licenses WHERE driver_id=3 AND category_id=1$q$, '1');
SELECT pg_temp.expect_value(39,'Procedure','... payment row created with the category fee (150)',
  $q$SELECT amount::INT::TEXT FROM payments WHERE driver_id=3 AND payment_type='License'$q$, '150');
SELECT pg_temp.expect_error(40,'Procedure','sp_issue_license: second live license in same category refused',
  $q$CALL sp_issue_license(3,1,2,'Cash',NULL)$q$, 'uq_one_live_license_per_category');

SELECT pg_temp.expect_ok(41,'Procedure','sp_renew_license: license 21 (expires in 5 days)',
  $q$CALL sp_renew_license(21,2,'Cash',NULL)$q$);
SELECT pg_temp.expect_value(42,'Procedure','... new expiry is 5 years after the old expiry',
  $q$SELECT (expiry_date - (CURRENT_DATE + 5) > 1700)::TEXT FROM driving_licenses WHERE license_id=21$q$, 'true');
SELECT pg_temp.expect_value(43,'Procedure','... renewal history row exists',
  $q$SELECT COUNT(*)::TEXT FROM license_renewals WHERE license_id=21$q$, '1');
SELECT pg_temp.expect_error(44,'Procedure','sp_renew_license: suspended license refused',
  $q$CALL sp_renew_license(14,2,'Cash',NULL)$q$, 'Suspended');

SELECT pg_temp.expect_ok(45,'Procedure','sp_pay_fine: pay ticket 4',
  $q$CALL sp_pay_fine(4,'Cash',2,NULL)$q$);
SELECT pg_temp.expect_value(46,'Procedure','... ticket is now Paid',
  $q$SELECT status FROM fines WHERE fine_id=4$q$, 'Paid');
SELECT pg_temp.expect_error(47,'Procedure','sp_pay_fine: paying the same ticket twice is refused',
  $q$CALL sp_pay_fine(4,'Cash',2,NULL)$q$, 'already Paid');

SELECT pg_temp.expect_ok(48,'Procedure','sp_refresh_statuses: housekeeping run',
  $q$CALL sp_refresh_statuses(0,0,0)$q$);
SELECT pg_temp.expect_value(49,'Procedure','... no unpaid fine is past its due date but still "Unpaid"',
  $q$SELECT COUNT(*)::TEXT FROM fines WHERE status='Unpaid' AND due_date < CURRENT_DATE$q$, '0');

-- ============================ FUNCTIONS ==============================
SELECT pg_temp.expect_value(50,'Function','fn_driver_age(2000-01-01, 2020-06-01) = 20',
  $q$SELECT fn_driver_age(DATE '2000-01-01', DATE '2020-06-01')::TEXT$q$, '20');
SELECT pg_temp.expect_value(51,'Function','fn_authenticate: correct password returns the officer',
  $q$SELECT role FROM fn_authenticate('admin','admin@2026')$q$, 'Admin');
SELECT pg_temp.expect_value(52,'Function','fn_authenticate: wrong password returns nothing',
  $q$SELECT COUNT(*)::TEXT FROM fn_authenticate('admin','wrong')$q$, '0');
SELECT pg_temp.expect_value(53,'Function','fn_license_is_valid: expired license is not valid',
  $q$SELECT fn_license_is_valid(22)::TEXT$q$, 'false');
SELECT pg_temp.expect_value(54,'Function','fn_license_is_valid: unknown license is not valid',
  $q$SELECT fn_license_is_valid(99999)::TEXT$q$, 'false');
SELECT pg_temp.expect_value(55,'Function','fn_revenue_report returns data for the last year',
  $q$SELECT (COUNT(*) > 0)::TEXT FROM fn_revenue_report(CURRENT_DATE-365, CURRENT_DATE)$q$, 'true');

-- ============================ VIEWS ==================================
SELECT pg_temp.expect_value(56,'View','v_dashboard_summary returns exactly one row',
  $q$SELECT COUNT(*)::TEXT FROM v_dashboard_summary$q$, '1');
SELECT pg_temp.expect_value(57,'View','v_unpaid_fines shows only Unpaid / Overdue',
  $q$SELECT COUNT(*)::TEXT FROM v_unpaid_fines WHERE status NOT IN ('Unpaid','Overdue')$q$, '0');
SELECT pg_temp.expect_value(58,'View','v_licenses_expiring_soon: all within 30 days',
  $q$SELECT COUNT(*)::TEXT FROM v_licenses_expiring_soon WHERE days_to_expiry > 30$q$, '0');
SELECT pg_temp.expect_value(59,'View','v_license_details has one row per license',
  $q$SELECT ((SELECT COUNT(*) FROM v_license_details) = (SELECT COUNT(*) FROM driving_licenses))::TEXT$q$, 'true');

-- ============================ RESULTS ================================
\set QUIET off
\echo
\echo '================  TEST RESULTS  ================'
SELECT test_no AS "#", category, description, result, actual
FROM   test_results
ORDER  BY test_no;

\echo '================  SUMMARY  ================'
SELECT category,
       COUNT(*)                                  AS tests,
       COUNT(*) FILTER (WHERE result = 'PASS')   AS passed,
       COUNT(*) FILTER (WHERE result = 'FAIL')   AS failed
FROM   test_results
GROUP  BY category
UNION ALL
SELECT 'TOTAL', COUNT(*), COUNT(*) FILTER (WHERE result = 'PASS'), COUNT(*) FILTER (WHERE result = 'FAIL')
FROM   test_results;

ROLLBACK;   -- undo everything the tests did
