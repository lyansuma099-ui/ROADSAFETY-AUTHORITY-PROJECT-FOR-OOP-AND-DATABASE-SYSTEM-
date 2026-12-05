-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 04_views.sql
-- Purpose : Views used by the PyQt6 application and for reporting.
--           Views hide JOIN complexity and give the GUI ready-to-display rows.
-- =====================================================================

-- Licenses with driver and category details ---------------------------
CREATE OR REPLACE VIEW v_license_details AS
SELECT  l.license_id,
        l.license_number,
        d.driver_id,
        d.first_name || ' ' || d.last_name       AS driver_name,
        d.national_id,
        c.category_id,
        c.code                                   AS category_code,
        c.description                            AS category_description,
        c.fee                                    AS fee,
        l.issue_date,
        l.expiry_date,
        l.status,
        (l.expiry_date - CURRENT_DATE)           AS days_to_expiry,
        (l.status = 'Active' AND l.expiry_date >= CURRENT_DATE) AS is_valid,
        o.full_name                              AS issued_by_name,
        (l.photo IS NOT NULL)                    AS has_photo
FROM    driving_licenses l
JOIN    drivers            d ON d.driver_id   = l.driver_id
JOIN    license_categories c ON c.category_id = l.category_id
JOIN    officers           o ON o.officer_id  = l.issued_by;

-- Active licenses that expire within 30 days --------------------------
CREATE OR REPLACE VIEW v_licenses_expiring_soon AS
SELECT  license_number, driver_name, category_code, expiry_date, days_to_expiry
FROM    v_license_details
WHERE   status = 'Active' AND days_to_expiry BETWEEN 0 AND 30
ORDER BY expiry_date;

-- Vehicles with owner, type and latest inspection ---------------------
CREATE OR REPLACE VIEW v_vehicle_details AS
SELECT  v.vehicle_id,
        v.plate_number,
        v.chassis_number,
        v.make, v.model, v.manufacture_year, v.color,
        t.type_id,
        t.name                                   AS vehicle_type,
        d.driver_id                              AS owner_id,
        d.first_name || ' ' || d.last_name       AS owner_name,
        v.registered_on,
        v.status,
        li.inspection_date                       AS last_inspection_date,
        li.result                                AS last_inspection_result,
        (v.photo IS NOT NULL)                    AS has_photo
FROM    vehicles v
JOIN    vehicle_types t ON t.type_id   = v.type_id
JOIN    drivers       d ON d.driver_id = v.owner_id
LEFT JOIN LATERAL (
        SELECT i.inspection_date, i.result
        FROM   inspections i
        WHERE  i.vehicle_id = v.vehicle_id
        ORDER  BY i.inspection_date DESC, i.inspection_id DESC
        LIMIT  1) li ON TRUE;

-- Vehicle permits with plate, type and remaining days -----------------
CREATE OR REPLACE VIEW v_permit_details AS
SELECT  p.permit_id,
        p.permit_number,
        v.vehicle_id,
        v.plate_number,
        pt.permit_type_id,
        pt.name                                  AS permit_type,
        p.issue_date,
        p.expiry_date,
        p.status,
        (p.expiry_date - CURRENT_DATE)           AS days_to_expiry,
        pt.fee,
        o.full_name                              AS issued_by_name
FROM    vehicle_permits p
JOIN    vehicles     v  ON v.vehicle_id      = p.vehicle_id
JOIN    permit_types pt ON pt.permit_type_id = p.permit_type_id
JOIN    officers     o  ON o.officer_id      = p.issued_by;

-- Traffic fines with all names ----------------------------------------
CREATE OR REPLACE VIEW v_fine_details AS
SELECT  f.fine_id,
        f.ticket_number,
        d.driver_id,
        d.first_name || ' ' || d.last_name       AS driver_name,
        v.vehicle_id,
        v.plate_number,
        vt.violation_id,
        vt.code                                  AS violation_code,
        vt.description                           AS violation,
        f.amount,
        f.demerit_points,
        f.issued_at,
        f.due_date,
        f.status,
        f.paid_at,
        f.location,
        o.full_name                              AS officer_name
FROM    fines f
JOIN    drivers         d  ON d.driver_id    = f.driver_id
JOIN    vehicles        v  ON v.vehicle_id   = f.vehicle_id
JOIN    violation_types vt ON vt.violation_id = f.violation_id
JOIN    officers        o  ON o.officer_id   = f.officer_id;

-- Fines still owed ----------------------------------------------------
CREATE OR REPLACE VIEW v_unpaid_fines AS
SELECT  ticket_number, driver_name, plate_number, violation, amount, due_date,
        GREATEST(CURRENT_DATE - due_date, 0) AS days_overdue, status
FROM    v_fine_details
WHERE   status IN ('Unpaid','Overdue')
ORDER BY due_date;

-- Driving tests -------------------------------------------------------
CREATE OR REPLACE VIEW v_test_details AS
SELECT  t.test_id,
        d.driver_id,
        d.first_name || ' ' || d.last_name       AS driver_name,
        c.category_id,
        c.code                                   AS category_code,
        t.test_type, t.test_date, t.score, t.passed,
        o.full_name                              AS examiner_name
FROM    driving_tests t
JOIN    drivers            d ON d.driver_id   = t.driver_id
JOIN    license_categories c ON c.category_id = t.category_id
JOIN    officers           o ON o.officer_id  = t.examiner_id;

-- Inspections ---------------------------------------------------------
CREATE OR REPLACE VIEW v_inspection_details AS
SELECT  i.inspection_id, v.vehicle_id, v.plate_number, i.inspection_date,
        i.result, i.odometer_km, i.remarks, o.full_name AS inspector_name
FROM    inspections i
JOIN    vehicles v ON v.vehicle_id  = i.vehicle_id
JOIN    officers o ON o.officer_id  = i.inspector_id;

-- Payment ledger ------------------------------------------------------
CREATE OR REPLACE VIEW v_payment_details AS
SELECT  p.payment_id, p.receipt_number,
        d.first_name || ' ' || d.last_name       AS driver_name,
        p.payment_type,
        COALESCE(l.license_number, vp.permit_number, f.ticket_number) AS reference,
        p.amount, p.method, p.paid_at,
        o.full_name                              AS received_by_name
FROM    payments p
JOIN    drivers  d ON d.driver_id  = p.driver_id
JOIN    officers o ON o.officer_id = p.received_by
LEFT JOIN driving_licenses l  ON l.license_id = p.license_id
LEFT JOIN vehicle_permits  vp ON vp.permit_id = p.permit_id
LEFT JOIN fines            f  ON f.fine_id    = p.fine_id;

-- Demerit points per driver (24-month rolling window) -----------------
CREATE OR REPLACE VIEW v_driver_demerit_summary AS
SELECT  d.driver_id,
        d.first_name || ' ' || d.last_name       AS driver_name,
        COUNT(f.fine_id)                         AS fines_last_24_months,
        COALESCE(SUM(f.demerit_points), 0)       AS demerit_points,
        CASE WHEN COALESCE(SUM(f.demerit_points),0) >= 12 THEN 'SUSPENSION LIMIT'
             WHEN COALESCE(SUM(f.demerit_points),0) >= 8  THEN 'At risk'
             ELSE 'Good standing' END            AS standing
FROM    drivers d
LEFT JOIN fines f ON f.driver_id = d.driver_id
                 AND f.status <> 'Cancelled'
                 AND f.issued_at >= NOW() - INTERVAL '24 months'
GROUP BY d.driver_id, d.first_name, d.last_name;

-- Revenue by month and payment type -----------------------------------
CREATE OR REPLACE VIEW v_monthly_revenue AS
SELECT  to_char(date_trunc('month', paid_at), 'YYYY-MM') AS month,
        payment_type,
        COUNT(*)                                          AS payments,
        SUM(amount)                                       AS total_amount
FROM    payments
GROUP BY date_trunc('month', paid_at), payment_type
ORDER BY date_trunc('month', paid_at) DESC, payment_type;

-- What each officer has done ------------------------------------------
CREATE OR REPLACE VIEW v_officer_activity AS
SELECT  o.officer_id, o.full_name, o.role,
        (SELECT COUNT(*) FROM driving_licenses l WHERE l.issued_by   = o.officer_id) AS licenses_issued,
        (SELECT COUNT(*) FROM driving_tests    t WHERE t.examiner_id = o.officer_id) AS tests_conducted,
        (SELECT COUNT(*) FROM inspections      i WHERE i.inspector_id = o.officer_id) AS inspections_done,
        (SELECT COUNT(*) FROM fines            f WHERE f.officer_id  = o.officer_id) AS fines_issued,
        (SELECT COUNT(*) FROM payments         p WHERE p.received_by = o.officer_id) AS payments_received
FROM    officers o;

-- One-row dashboard summary -------------------------------------------
CREATE OR REPLACE VIEW v_dashboard_summary AS
SELECT
    (SELECT COUNT(*) FROM drivers          WHERE is_active)                               AS active_drivers,
    (SELECT COUNT(*) FROM vehicles         WHERE status = 'Active')                       AS active_vehicles,
    (SELECT COUNT(*) FROM driving_licenses WHERE status = 'Active' AND expiry_date >= CURRENT_DATE) AS valid_licenses,
    (SELECT COUNT(*) FROM driving_licenses WHERE status = 'Suspended')                    AS suspended_licenses,
    (SELECT COUNT(*) FROM v_licenses_expiring_soon)                                       AS licenses_expiring_30d,
    (SELECT COUNT(*) FROM vehicle_permits  WHERE status = 'Active' AND expiry_date >= CURRENT_DATE) AS valid_permits,
    (SELECT COUNT(*) FROM fines            WHERE status IN ('Unpaid','Overdue'))          AS unpaid_fines,
    (SELECT COALESCE(SUM(amount),0) FROM fines WHERE status IN ('Unpaid','Overdue'))      AS unpaid_fines_amount,
    (SELECT COALESCE(SUM(amount),0) FROM payments
        WHERE paid_at >= date_trunc('month', CURRENT_DATE))                               AS revenue_this_month;
