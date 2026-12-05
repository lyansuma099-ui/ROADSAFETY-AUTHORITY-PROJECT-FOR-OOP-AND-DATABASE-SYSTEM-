"""Integration tests: Python  <->  PostgreSQL.

Needs psycopg2 and the database built with backend/run_all.sh (sample data).
The tests CHANGE data, so rebuild the database afterwards.   Run:
    python -m unittest tests.test_database -v
They are skipped automatically when PostgreSQL is not reachable.
"""
import os
import sys
import unittest
from datetime import date

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from config import DB_SETTINGS                                              # noqa: E402
from database.connection import Database                                   # noqa: E402
from database.repositories import (DriverRepository, FineRepository, InspectionRepository,   # noqa: E402
                                   LicenseRepository, LookupRepository, OfficerRepository,
                                   PaymentRepository, PermitRepository, ReportRepository,
                                   TestRepository, VehicleRepository)
from models import (Driver, DrivingLicense, DrivingTest, Fine, Inspection, Officer,          # noqa: E402
                    Vehicle, VehiclePermit)
from models.errors import DatabaseError                                      # noqa: E402

db = Database.configure(DB_SETTINGS)
try:
    db.connect()
    AVAILABLE = True
except DatabaseError:
    AVAILABLE = False


@unittest.skipUnless(AVAILABLE, "PostgreSQL / road_safety_db is not reachable")
class TestRepositories(unittest.TestCase):
    def test_authenticate(self):
        repo = OfficerRepository(db)
        officer = repo.authenticate("admin", "admin@2026")
        self.assertIsNotNone(officer)
        self.assertEqual(officer.role, "Admin")
        self.assertIsNone(repo.authenticate("admin", "wrong"))

    def test_driver_crud(self):
        repo = DriverRepository(db)
        driver = Driver(national_id="SL-TEST-1", first_name="test", last_name="person",
                        date_of_birth="1995-02-03", gender="M", phone="+23277000111",
                        email="t@example.sl", address="1 Test Rd", district_id=1)
        driver.validate()
        new_id = repo.insert(driver)
        self.assertEqual(repo.get(new_id).full_name, "Test Person")
        self.assertEqual(len(repo.list_all("SL-TEST-1")), 1)
        stored = repo.get(new_id)
        stored.phone = "+23278999888"
        repo.update(stored)
        self.assertEqual(repo.get(new_id).phone, "+23278999888")
        repo.delete(new_id)
        self.assertIsNone(repo.get(new_id))

    def test_database_rejects_duplicate_national_id(self):
        repo = DriverRepository(db)
        existing = repo.list_all()[0]
        clone = Driver(national_id=existing.national_id, first_name="a", last_name="b",
                       date_of_birth="1990-01-01", gender="M", district_id=1)
        with self.assertRaises(DatabaseError) as ctx:
            repo.insert(clone)
        self.assertIn("duplicate key", str(ctx.exception))

    def test_vehicle_insert_and_view(self):
        repo = VehicleRepository(db)
        v = Vehicle(plate_number="tst 1234", chassis_number="chtest1", owner_id=1, type_id=3,
                    make="Toyota", model="Corolla", manufacture_year=2019, color="Red")
        v.validate()
        new_id = repo.insert(v)
        stored = repo.get(new_id)
        self.assertEqual(stored.plate_number, "TST 1234")
        self.assertTrue(stored.extra("owner_name"))
        self.assertEqual(stored.type_id, 3)

    def test_issue_license_through_procedure(self):
        repo = LicenseRepository(db)
        lic = DrivingLicense(driver_id=3, category_id=1, issued_by=2, payment_method="Cash")
        lic.validate()
        new_id = repo.insert(lic)
        stored = repo.get(new_id)
        self.assertEqual(stored.status, "Active")
        self.assertEqual(stored.calculate_fee().amount, 150)
        self.assertTrue(stored.is_valid())

    def test_license_trigger_message_reaches_python(self):
        repo = LicenseRepository(db)
        with self.assertRaises(DatabaseError) as ctx:
            repo.insert(DrivingLicense(driver_id=4, category_id=2, issued_by=2))
        self.assertIn("requires at least 18", str(ctx.exception))

    def test_renew_license(self):
        repo = LicenseRepository(db)
        new_expiry = repo.renew(21, 2, "Cash")
        self.assertIsInstance(new_expiry, date)
        self.assertGreater(new_expiry, date.today())
        with self.assertRaises(DatabaseError):
            repo.renew(14, 2, "Cash")                  # suspended license

    def test_fine_defaults_and_payment(self):
        repo = FineRepository(db)
        fine = Fine(driver_id=5, violation_id=11, officer_id=9, location="Unit test",
                    vehicle_id=db.fetch_one("SELECT vehicle_id FROM vehicles WHERE owner_id = 5 LIMIT 1")["vehicle_id"])
        new_id = repo.insert(fine)
        stored = repo.get(new_id)
        self.assertEqual(stored.amount, 100)
        self.assertTrue(stored.ticket_number.startswith("TKT-"))
        receipt = repo.pay(new_id, "Cash", 2)
        self.assertTrue(receipt.startswith("RCT-"))
        self.assertEqual(repo.get(new_id).status, "Paid")
        with self.assertRaises(DatabaseError):
            repo.pay(new_id, "Cash", 2)

    def test_tests_inspections_permits_payments_lists(self):
        self.assertTrue(TestRepository(db).list_all())
        self.assertTrue(InspectionRepository(db).list_all())
        self.assertTrue(PermitRepository(db).list_all())
        self.assertTrue(PaymentRepository(db).list_all())
        t = DrivingTest(driver_id=1, category_id=1, test_type="Theory", score=77, examiner_id=5)
        TestRepository(db).insert(t)
        with self.assertRaises(DatabaseError):                      # a clerk may not record inspections
            InspectionRepository(db).insert(Inspection(vehicle_id=1, inspector_id=2, result="Pass"))

    def test_permit_rule_stolen_vehicle(self):
        with self.assertRaises(DatabaseError) as ctx:
            PermitRepository(db).insert(VehiclePermit(vehicle_id=6, permit_type_id=3, issued_by=2))
        self.assertIn("Stolen", str(ctx.exception))

    def test_officer_create_and_login(self):
        repo = OfficerRepository(db)
        o = Officer(badge_number="RSA-T1", full_name="Test Officer", role="Inspector", district_id=1,
                    username="test.officer", password="Passw0rd!")
        o.validate()
        repo.insert(o)
        self.assertIsNotNone(repo.authenticate("test.officer", "Passw0rd!"))
        stored = repo.get(o.id)
        stored.username = "renamed"
        with self.assertRaises(DatabaseError):
            repo.update(stored)                                      # username changed, no new password

    def test_lookups_and_reports(self):
        look = LookupRepository(db)
        for name in ("districts", "categories", "vehicle_types", "permit_types", "violations", "drivers", "vehicles"):
            self.assertTrue(getattr(look, name)(), name)
        rep = ReportRepository(db)
        for name in rep.REPORTS:
            headers, rows = rep.run(name)
            self.assertTrue(headers, name)
        self.assertIn("active_drivers", rep.dashboard())
        headers, rows = rep.revenue_between(date(2000, 1, 1), date.today())
        self.assertTrue(rows)
        self.assertEqual(len(rep.housekeeping()), 3)


if __name__ == "__main__":
    unittest.main()
