-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 07_triggers.sql
-- Purpose : Business rules enforced automatically by the database, so they
--           apply no matter which program (or psql) changes the data.
-- Rules   :
--   T1  Driver data cleaning + minimum registration age (16)
--   T2  Vehicle plate / chassis normalisation (upper case)
--   T3  License eligibility: minimum age + passed Theory AND Practical test
--   T4  Permit eligibility: active vehicle + recent passed inspection
--   T5  Fine defaults: amount, points, due date, ticket number
--   T6  12 demerit points => all Active licenses are suspended automatically
--   T7  Paid fines are locked; paid_at is stamped automatically
--   T8  License status protection (auto-expire, revoked can never return)
--   T9  Payment validation (amount must match the tariff / fine)
--   T10 Payments are an immutable ledger (no UPDATE / DELETE)
--   T11 Role checks: only the right kind of officer may record tests,
--       inspections and fines
--   T12 Audit trail of changes to the important tables
-- =====================================================================

-- ---------------------------------------------------------------- T1
CREATE OR REPLACE FUNCTION fn_driver_before_write() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    NEW.first_name := initcap(trim(NEW.first_name));
    NEW.last_name  := initcap(trim(NEW.last_name));
    NEW.email      := lower(NULLIF(trim(NEW.email), ''));
    IF fn_driver_age(NEW.date_of_birth) < 16 THEN
        RAISE EXCEPTION 'Driver must be at least 16 years old (date of birth: %)', NEW.date_of_birth
              USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_driver_before_write
    BEFORE INSERT OR UPDATE ON drivers
    FOR EACH ROW EXECUTE FUNCTION fn_driver_before_write();

-- ---------------------------------------------------------------- T2
CREATE OR REPLACE FUNCTION fn_vehicle_before_write() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    NEW.plate_number   := upper(trim(NEW.plate_number));
    NEW.chassis_number := upper(trim(NEW.chassis_number));
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_vehicle_before_write
    BEFORE INSERT OR UPDATE ON vehicles
    FOR EACH ROW EXECUTE FUNCTION fn_vehicle_before_write();

-- ---------------------------------------------------------------- T3
CREATE OR REPLACE FUNCTION fn_license_eligibility() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_driver drivers%ROWTYPE;
    v_cat    license_categories%ROWTYPE;
    v_age    INT;
BEGIN
    SELECT * INTO v_driver FROM drivers WHERE driver_id = NEW.driver_id;
    SELECT * INTO v_cat    FROM license_categories WHERE category_id = NEW.category_id;

    IF NOT v_driver.is_active THEN
        RAISE EXCEPTION 'Driver % % is inactive and cannot receive a license',
              v_driver.first_name, v_driver.last_name;
    END IF;

    v_age := fn_driver_age(v_driver.date_of_birth, NEW.issue_date);
    IF v_age < v_cat.min_age THEN
        RAISE EXCEPTION 'Driver is % years old; category % requires at least % years',
              v_age, v_cat.code, v_cat.min_age USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM driving_tests
                   WHERE driver_id = NEW.driver_id AND category_id = NEW.category_id
                     AND test_type = 'Theory' AND passed) THEN
        RAISE EXCEPTION 'Driver has not passed the Theory test for category %', v_cat.code
              USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM driving_tests
                   WHERE driver_id = NEW.driver_id AND category_id = NEW.category_id
                     AND test_type = 'Practical' AND passed) THEN
        RAISE EXCEPTION 'Driver has not passed the Practical test for category %', v_cat.code
              USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.license_number IS NULL THEN
        NEW.license_number := fn_doc_number('DL','seq_license_no');
    END IF;
    IF NEW.expiry_date IS NULL THEN
        NEW.expiry_date := NEW.issue_date + make_interval(years => v_cat.validity_years);
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_license_eligibility
    BEFORE INSERT ON driving_licenses
    FOR EACH ROW EXECUTE FUNCTION fn_license_eligibility();

-- ---------------------------------------------------------------- T4
CREATE OR REPLACE FUNCTION fn_permit_eligibility() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_vehicle vehicles%ROWTYPE;
    v_type    permit_types%ROWTYPE;
BEGIN
    SELECT * INTO v_vehicle FROM vehicles      WHERE vehicle_id      = NEW.vehicle_id;
    SELECT * INTO v_type    FROM permit_types  WHERE permit_type_id  = NEW.permit_type_id;

    IF v_vehicle.status <> 'Active' THEN
        RAISE EXCEPTION 'Vehicle % is % and cannot receive a permit', v_vehicle.plate_number, v_vehicle.status
              USING ERRCODE = 'check_violation';
    END IF;

    IF v_type.name = 'Road Worthiness Certificate' AND NOT EXISTS (
            SELECT 1 FROM inspections
            WHERE vehicle_id = NEW.vehicle_id AND result = 'Pass'
              AND inspection_date BETWEEN NEW.issue_date - 90 AND NEW.issue_date) THEN
        RAISE EXCEPTION 'Vehicle % has no passed inspection in the last 90 days; Road Worthiness Certificate refused',
              v_vehicle.plate_number USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.permit_number IS NULL THEN
        NEW.permit_number := fn_doc_number('VP','seq_permit_no');
    END IF;
    IF NEW.expiry_date IS NULL THEN
        NEW.expiry_date := NEW.issue_date + make_interval(months => v_type.validity_months);
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_permit_eligibility
    BEFORE INSERT ON vehicle_permits
    FOR EACH ROW EXECUTE FUNCTION fn_permit_eligibility();

-- ---------------------------------------------------------------- T5
CREATE OR REPLACE FUNCTION fn_fine_defaults() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_viol violation_types%ROWTYPE;
BEGIN
    SELECT * INTO v_viol FROM violation_types WHERE violation_id = NEW.violation_id;
    NEW.amount         := COALESCE(NEW.amount, v_viol.fine_amount);
    NEW.demerit_points := COALESCE(NEW.demerit_points, v_viol.demerit_points);
    NEW.due_date       := COALESCE(NEW.due_date, NEW.issued_at::DATE + 30);
    NEW.ticket_number  := COALESCE(NEW.ticket_number, fn_doc_number('TKT','seq_ticket_no'));
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_fine_defaults
    BEFORE INSERT ON fines
    FOR EACH ROW EXECUTE FUNCTION fn_fine_defaults();

-- ---------------------------------------------------------------- T6
CREATE OR REPLACE FUNCTION fn_fine_suspend_on_points() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_points INT;
    v_count  INT;
BEGIN
    IF NEW.status = 'Cancelled' THEN
        RETURN NEW;
    END IF;
    v_points := fn_demerit_points(NEW.driver_id);
    IF v_points >= 12 THEN
        UPDATE driving_licenses SET status = 'Suspended'
        WHERE  driver_id = NEW.driver_id AND status = 'Active';
        GET DIAGNOSTICS v_count = ROW_COUNT;
        IF v_count > 0 THEN
            RAISE NOTICE 'Driver % reached % demerit points: % license(s) suspended automatically',
                         NEW.driver_id, v_points, v_count;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_fine_suspend_on_points
    AFTER INSERT ON fines
    FOR EACH ROW EXECUTE FUNCTION fn_fine_suspend_on_points();

-- ---------------------------------------------------------------- T7
CREATE OR REPLACE FUNCTION fn_fine_before_update() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status = 'Paid' THEN
        RAISE EXCEPTION 'Ticket % is already paid and can no longer be changed', OLD.ticket_number
              USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.status = 'Paid' AND NEW.paid_at IS NULL THEN
        NEW.paid_at := NOW();
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_fine_before_update
    BEFORE UPDATE ON fines
    FOR EACH ROW EXECUTE FUNCTION fn_fine_before_update();

-- ---------------------------------------------------------------- T8
CREATE OR REPLACE FUNCTION fn_license_before_update() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status = 'Revoked' AND NEW.status <> 'Revoked' THEN
        RAISE EXCEPTION 'License % was revoked and can never be reactivated', OLD.license_number
              USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.status = 'Active' AND NEW.expiry_date < CURRENT_DATE THEN
        RAISE NOTICE 'License % expired on %; status set to Expired instead of Active',
                     NEW.license_number, NEW.expiry_date;
        NEW.status := 'Expired';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_license_before_update
    BEFORE UPDATE ON driving_licenses
    FOR EACH ROW EXECUTE FUNCTION fn_license_before_update();

-- ---------------------------------------------------------------- T9
CREATE OR REPLACE FUNCTION fn_payment_validate() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_expected NUMERIC;
    v_driver   INT;
    v_status   VARCHAR;
BEGIN
    IF NEW.receipt_number IS NULL THEN
        NEW.receipt_number := fn_doc_number('RCT','seq_receipt_no');
    END IF;

    IF NEW.payment_type IN ('License','License Renewal') THEN
        SELECT c.fee, l.driver_id INTO v_expected, v_driver
        FROM   driving_licenses l JOIN license_categories c ON c.category_id = l.category_id
        WHERE  l.license_id = NEW.license_id;
        IF v_driver IS DISTINCT FROM NEW.driver_id THEN
            RAISE EXCEPTION 'Payment driver does not match the license holder';
        END IF;
    ELSIF NEW.payment_type = 'Vehicle Permit' THEN
        SELECT pt.fee INTO v_expected
        FROM   vehicle_permits p JOIN permit_types pt ON pt.permit_type_id = p.permit_type_id
        WHERE  p.permit_id = NEW.permit_id;
    ELSE
        SELECT amount, driver_id, status INTO v_expected, v_driver, v_status
        FROM   fines WHERE fine_id = NEW.fine_id;
        IF v_driver IS DISTINCT FROM NEW.driver_id THEN
            RAISE EXCEPTION 'Payment driver does not match the ticket holder';
        END IF;
        IF v_status NOT IN ('Unpaid','Overdue') THEN
            RAISE EXCEPTION 'This ticket is % and cannot be paid', v_status;
        END IF;
    END IF;

    IF NEW.amount <> v_expected THEN
        RAISE EXCEPTION 'Incorrect amount: % paid but % is due', NEW.amount, v_expected
              USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_payment_validate
    BEFORE INSERT ON payments
    FOR EACH ROW EXECUTE FUNCTION fn_payment_validate();

-- ---------------------------------------------------------------- T10
CREATE OR REPLACE FUNCTION fn_payment_immutable() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'Payments are a permanent ledger and cannot be % (receipt %)',
          CASE TG_OP WHEN 'UPDATE' THEN 'changed' ELSE 'deleted' END, OLD.receipt_number
          USING ERRCODE = 'restrict_violation';
END;
$$;
CREATE TRIGGER trg_payment_immutable
    BEFORE UPDATE OR DELETE ON payments
    FOR EACH ROW EXECUTE FUNCTION fn_payment_immutable();

-- ---------------------------------------------------------------- T11
-- usage: fn_require_officer_role('<column holding officer id>', '<allowed role>', ...)
-- The Admin role is always allowed.
CREATE OR REPLACE FUNCTION fn_require_officer_role() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_officer_id INT := (to_jsonb(NEW) ->> TG_ARGV[0])::INT;
    v_role       VARCHAR;
BEGIN
    SELECT role INTO v_role FROM officers WHERE officer_id = v_officer_id AND is_active;
    IF v_role IS NULL THEN
        RAISE EXCEPTION 'Officer % does not exist or is inactive', v_officer_id;
    END IF;
    IF v_role <> 'Admin' AND NOT (v_role = ANY (TG_ARGV[1:])) THEN
        RAISE EXCEPTION 'Officer role "%" is not allowed to perform this action (allowed: %)',
              v_role, array_to_string(TG_ARGV[1:], ', ') USING ERRCODE = 'insufficient_privilege';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_tests_role
    BEFORE INSERT ON driving_tests
    FOR EACH ROW EXECUTE FUNCTION fn_require_officer_role('examiner_id', 'Examiner');
CREATE TRIGGER trg_inspections_role
    BEFORE INSERT ON inspections
    FOR EACH ROW EXECUTE FUNCTION fn_require_officer_role('inspector_id', 'Inspector');
CREATE TRIGGER trg_fines_role
    BEFORE INSERT ON fines
    FOR EACH ROW EXECUTE FUNCTION fn_require_officer_role('officer_id', 'Traffic Officer');

-- ---------------------------------------------------------------- T12
-- usage: fn_audit('<primary key column>')
CREATE OR REPLACE FUNCTION fn_audit() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_row JSONB;
BEGIN
    -- the 'photo' column (binary image) is left out of the log so the audit trail stays small
    v_row := to_jsonb(CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END) - 'photo';
    INSERT INTO audit_log (table_name, operation, record_id, old_data, new_data)
    VALUES (TG_TABLE_NAME, TG_OP, (v_row ->> TG_ARGV[0])::INT,
            CASE WHEN TG_OP IN ('UPDATE','DELETE') THEN to_jsonb(OLD) - 'photo' END,
            CASE WHEN TG_OP IN ('INSERT','UPDATE') THEN to_jsonb(NEW) - 'photo' END);
    RETURN NULL;
END;
$$;
CREATE TRIGGER trg_audit_drivers  AFTER INSERT OR UPDATE OR DELETE ON drivers
    FOR EACH ROW EXECUTE FUNCTION fn_audit('driver_id');
CREATE TRIGGER trg_audit_vehicles AFTER INSERT OR UPDATE OR DELETE ON vehicles
    FOR EACH ROW EXECUTE FUNCTION fn_audit('vehicle_id');
CREATE TRIGGER trg_audit_licenses AFTER INSERT OR UPDATE OR DELETE ON driving_licenses
    FOR EACH ROW EXECUTE FUNCTION fn_audit('license_id');
CREATE TRIGGER trg_audit_permits  AFTER INSERT OR UPDATE OR DELETE ON vehicle_permits
    FOR EACH ROW EXECUTE FUNCTION fn_audit('permit_id');
CREATE TRIGGER trg_audit_fines    AFTER INSERT OR UPDATE OR DELETE ON fines
    FOR EACH ROW EXECUTE FUNCTION fn_audit('fine_id');
CREATE TRIGGER trg_audit_payments AFTER INSERT ON payments
    FOR EACH ROW EXECUTE FUNCTION fn_audit('payment_id');
