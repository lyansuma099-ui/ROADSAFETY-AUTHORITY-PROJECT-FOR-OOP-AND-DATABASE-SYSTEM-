-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 06_functions_procedures.sql
-- Purpose : Business logic stored inside the database.
--           FUNCTIONS return a value / table.   PROCEDURES (CALL) change data.
-- Each procedure runs as ONE atomic transaction: if any step fails, every
-- step is rolled back automatically (e.g. no license without its payment).
-- =====================================================================

-- ---------------------------------------------------------------------
-- FUNCTIONS
-- ---------------------------------------------------------------------

-- Age in whole years on a given date
CREATE OR REPLACE FUNCTION fn_driver_age(p_dob DATE, p_on DATE DEFAULT CURRENT_DATE)
RETURNS INT LANGUAGE sql IMMUTABLE AS $$
    SELECT date_part('year', age(p_on, p_dob))::INT;
$$;

-- Demerit points in the last 24 months (cancelled tickets do not count)
CREATE OR REPLACE FUNCTION fn_demerit_points(p_driver_id INT)
RETURNS INT LANGUAGE sql STABLE AS $$
    SELECT COALESCE(SUM(demerit_points), 0)::INT
    FROM   fines
    WHERE  driver_id = p_driver_id
      AND  status <> 'Cancelled'
      AND  issued_at >= NOW() - INTERVAL '24 months';
$$;

-- Is a license usable today?
CREATE OR REPLACE FUNCTION fn_license_is_valid(p_license_id INT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
    SELECT COALESCE((SELECT status = 'Active' AND expiry_date >= CURRENT_DATE
                     FROM driving_licenses WHERE license_id = p_license_id), FALSE);
$$;

-- Builds numbers such as DL-2026-001031 from a sequence
CREATE OR REPLACE FUNCTION fn_doc_number(p_prefix TEXT, p_sequence TEXT)
RETURNS TEXT LANGUAGE sql AS $$
    SELECT p_prefix || '-' || to_char(CURRENT_DATE, 'YYYY') || '-' ||
           lpad(nextval(p_sequence::regclass)::TEXT, 6, '0');
$$;

-- Login check used by the application (password is hashed inside the DB).
-- Hash rule: SHA-256 of  "username:password"
CREATE OR REPLACE FUNCTION fn_authenticate(p_username VARCHAR, p_password VARCHAR)
RETURNS TABLE (officer_id INT, full_name VARCHAR, role VARCHAR, badge_number VARCHAR)
LANGUAGE sql STABLE AS $$
    SELECT o.officer_id, o.full_name, o.role, o.badge_number
    FROM   officers o
    WHERE  o.username = p_username
      AND  o.is_active
      AND  o.password_hash = encode(sha256(convert_to(p_username || ':' || p_password, 'UTF8')), 'hex');
$$;

-- Revenue between two dates, grouped by payment type
CREATE OR REPLACE FUNCTION fn_revenue_report(p_from DATE, p_to DATE)
RETURNS TABLE (payment_type VARCHAR, payments_count BIGINT, total_amount NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT p.payment_type, COUNT(*), SUM(p.amount)
    FROM   payments p
    WHERE  p.paid_at::DATE BETWEEN p_from AND p_to
    GROUP  BY p.payment_type
    ORDER  BY SUM(p.amount) DESC;
$$;

-- Everything known about one driver, as a single result set
CREATE OR REPLACE FUNCTION fn_driver_summary(p_driver_id INT)
RETURNS TABLE (driver_name TEXT, age INT, licenses BIGINT, vehicles BIGINT,
               demerit_points INT, unpaid_fines_total NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT d.first_name || ' ' || d.last_name,
           fn_driver_age(d.date_of_birth),
           (SELECT COUNT(*) FROM driving_licenses l WHERE l.driver_id = d.driver_id),
           (SELECT COUNT(*) FROM vehicles v         WHERE v.owner_id  = d.driver_id),
           fn_demerit_points(d.driver_id),
           (SELECT COALESCE(SUM(f.amount),0) FROM fines f
             WHERE f.driver_id = d.driver_id AND f.status IN ('Unpaid','Overdue'))
    FROM   drivers d
    WHERE  d.driver_id = p_driver_id;
$$;

-- ---------------------------------------------------------------------
-- STORED PROCEDURES
-- ---------------------------------------------------------------------

-- Issue a new driving license AND record its payment (one transaction)
CREATE OR REPLACE PROCEDURE sp_issue_license(
    p_driver_id   INT,
    p_category_id INT,
    p_officer_id  INT,
    p_method      VARCHAR,
    INOUT p_license_id INT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_cat license_categories%ROWTYPE;
BEGIN
    SELECT * INTO v_cat FROM license_categories WHERE category_id = p_category_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'License category % does not exist', p_category_id;
    END IF;

    -- Eligibility (age, passed tests) is enforced by trigger trg_license_eligibility
    INSERT INTO driving_licenses (license_number, driver_id, category_id, issue_date, expiry_date, status, issued_by)
    VALUES (fn_doc_number('DL','seq_license_no'), p_driver_id, p_category_id, CURRENT_DATE,
            CURRENT_DATE + make_interval(years => v_cat.validity_years), 'Active', p_officer_id)
    RETURNING license_id INTO p_license_id;

    INSERT INTO payments (receipt_number, driver_id, payment_type, license_id, amount, method, received_by)
    VALUES (fn_doc_number('RCT','seq_receipt_no'), p_driver_id, 'License', p_license_id,
            v_cat.fee, p_method, p_officer_id);
END;
$$;

-- Renew a license: payment + renewal history + new expiry date
CREATE OR REPLACE PROCEDURE sp_renew_license(
    p_license_id INT,
    p_officer_id INT,
    p_method     VARCHAR,
    INOUT p_new_expiry DATE DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_lic     driving_licenses%ROWTYPE;
    v_cat     license_categories%ROWTYPE;
    v_pay_id  INT;
BEGIN
    SELECT * INTO v_lic FROM driving_licenses WHERE license_id = p_license_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'License % does not exist', p_license_id;
    END IF;
    IF v_lic.status IN ('Suspended','Revoked') THEN
        RAISE EXCEPTION 'License % is % and cannot be renewed', v_lic.license_number, v_lic.status;
    END IF;
    IF fn_demerit_points(v_lic.driver_id) >= 12 THEN
        RAISE EXCEPTION 'Driver has reached the 12 demerit-point limit; renewal refused';
    END IF;

    SELECT * INTO v_cat FROM license_categories WHERE category_id = v_lic.category_id;

    -- renew from the later of (old expiry, today) so early renewals lose no time
    p_new_expiry := GREATEST(v_lic.expiry_date, CURRENT_DATE) + make_interval(years => v_cat.validity_years);

    INSERT INTO payments (receipt_number, driver_id, payment_type, license_id, amount, method, received_by)
    VALUES (fn_doc_number('RCT','seq_receipt_no'), v_lic.driver_id, 'License Renewal', p_license_id,
            v_cat.fee, p_method, p_officer_id)
    RETURNING payment_id INTO v_pay_id;

    INSERT INTO license_renewals (license_id, previous_expiry, new_expiry, renewed_by, payment_id)
    VALUES (p_license_id, v_lic.expiry_date, p_new_expiry, p_officer_id, v_pay_id);

    UPDATE driving_licenses
    SET    expiry_date = p_new_expiry, status = 'Active'
    WHERE  license_id = p_license_id;
END;
$$;

-- Pay a traffic fine: payment + fine marked Paid (one transaction)
CREATE OR REPLACE PROCEDURE sp_pay_fine(
    p_fine_id    INT,
    p_method     VARCHAR,
    p_officer_id INT,
    INOUT p_receipt VARCHAR DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_fine fines%ROWTYPE;
BEGIN
    SELECT * INTO v_fine FROM fines WHERE fine_id = p_fine_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Fine % does not exist', p_fine_id;
    END IF;
    IF v_fine.status NOT IN ('Unpaid','Overdue') THEN
        RAISE EXCEPTION 'Ticket % is already % and cannot be paid', v_fine.ticket_number, v_fine.status;
    END IF;

    p_receipt := fn_doc_number('RCT','seq_receipt_no');
    INSERT INTO payments (receipt_number, driver_id, payment_type, fine_id, amount, method, received_by)
    VALUES (p_receipt, v_fine.driver_id, 'Fine', p_fine_id, v_fine.amount, p_method, p_officer_id);

    UPDATE fines SET status = 'Paid', paid_at = NOW() WHERE fine_id = p_fine_id;
END;
$$;

-- Issue a vehicle permit AND record its payment
CREATE OR REPLACE PROCEDURE sp_issue_vehicle_permit(
    p_vehicle_id     INT,
    p_permit_type_id INT,
    p_officer_id     INT,
    p_method         VARCHAR,
    INOUT p_permit_id INT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_type   permit_types%ROWTYPE;
    v_owner  INT;
BEGIN
    SELECT * INTO v_type FROM permit_types WHERE permit_type_id = p_permit_type_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Permit type % does not exist', p_permit_type_id;
    END IF;
    SELECT owner_id INTO v_owner FROM vehicles WHERE vehicle_id = p_vehicle_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Vehicle % does not exist', p_vehicle_id;
    END IF;

    -- Vehicle status and the inspection rule are enforced by trg_permit_eligibility
    INSERT INTO vehicle_permits (permit_number, vehicle_id, permit_type_id, issue_date, expiry_date, status, issued_by)
    VALUES (fn_doc_number('VP','seq_permit_no'), p_vehicle_id, p_permit_type_id, CURRENT_DATE,
            CURRENT_DATE + make_interval(months => v_type.validity_months), 'Active', p_officer_id)
    RETURNING permit_id INTO p_permit_id;

    INSERT INTO payments (receipt_number, driver_id, payment_type, permit_id, amount, method, received_by)
    VALUES (fn_doc_number('RCT','seq_receipt_no'), v_owner, 'Vehicle Permit', p_permit_id,
            v_type.fee, p_method, p_officer_id);
END;
$$;

-- Daily housekeeping: expire licenses/permits and mark late fines Overdue
CREATE OR REPLACE PROCEDURE sp_refresh_statuses(
    INOUT p_licenses_expired INT DEFAULT 0,
    INOUT p_permits_expired  INT DEFAULT 0,
    INOUT p_fines_overdue    INT DEFAULT 0)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE driving_licenses SET status = 'Expired'
    WHERE  status = 'Active' AND expiry_date < CURRENT_DATE;
    GET DIAGNOSTICS p_licenses_expired = ROW_COUNT;

    UPDATE vehicle_permits SET status = 'Expired'
    WHERE  status = 'Active' AND expiry_date < CURRENT_DATE;
    GET DIAGNOSTICS p_permits_expired = ROW_COUNT;

    UPDATE fines SET status = 'Overdue'
    WHERE  status = 'Unpaid' AND due_date < CURRENT_DATE;
    GET DIAGNOSTICS p_fines_overdue = ROW_COUNT;
END;
$$;
