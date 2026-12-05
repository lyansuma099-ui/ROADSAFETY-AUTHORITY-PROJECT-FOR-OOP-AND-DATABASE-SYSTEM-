-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 05_indexes.sql
-- Purpose : Extra indexes for the searches and joins the application uses most.
-- Note    : PRIMARY KEY and UNIQUE constraints already create indexes on
--           national_id, plate_number, license_number, receipt_number, etc.
-- =====================================================================

-- Searching drivers by name (case-insensitive search box in the GUI)
CREATE INDEX IF NOT EXISTS idx_drivers_name_lower   ON drivers (lower(last_name), lower(first_name));
CREATE INDEX IF NOT EXISTS idx_drivers_district     ON drivers (district_id);

-- Licenses: joins on driver, and the "expiring soon" report
CREATE INDEX IF NOT EXISTS idx_licenses_driver      ON driving_licenses (driver_id);
CREATE INDEX IF NOT EXISTS idx_licenses_active_exp  ON driving_licenses (expiry_date) WHERE status = 'Active';

-- Vehicles and permits
CREATE INDEX IF NOT EXISTS idx_vehicles_owner       ON vehicles (owner_id);
CREATE INDEX IF NOT EXISTS idx_permits_vehicle      ON vehicle_permits (vehicle_id, expiry_date DESC);
CREATE INDEX IF NOT EXISTS idx_permits_active_exp   ON vehicle_permits (expiry_date) WHERE status = 'Active';

-- Tests and inspections (eligibility checks look up the latest rows)
CREATE INDEX IF NOT EXISTS idx_tests_driver_cat     ON driving_tests (driver_id, category_id, test_type) WHERE passed;
CREATE INDEX IF NOT EXISTS idx_inspections_vehicle  ON inspections (vehicle_id, inspection_date DESC);

-- Fines: owed fines per driver, and demerit-point window
CREATE INDEX IF NOT EXISTS idx_fines_driver_issued  ON fines (driver_id, issued_at DESC);
CREATE INDEX IF NOT EXISTS idx_fines_unpaid         ON fines (due_date) WHERE status IN ('Unpaid','Overdue');

-- Payments: ledger by driver and by date (monthly revenue report)
CREATE INDEX IF NOT EXISTS idx_payments_driver      ON payments (driver_id);
CREATE INDEX IF NOT EXISTS idx_payments_paid_at     ON payments (paid_at);

-- Audit trail lookups
CREATE INDEX IF NOT EXISTS idx_audit_table_record   ON audit_log (table_name, record_id);
