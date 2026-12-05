"""Tests for the photo feature (drivers, vehicles, licenses).  Needs the database; they CHANGE data, so rebuild afterwards.
    python -m unittest tests.test_photos -v
"""
import os
import sys
import unittest
from datetime import date

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from config import DB_SETTINGS                                              # noqa: E402
from database.connection import Database                                   # noqa: E402
from database.repositories import DriverRepository, LicenseRepository, ReportRepository, VehicleRepository  # noqa: E402
from models import Driver, DrivingLicense, Vehicle                         # noqa: E402
from models.errors import DatabaseError                                      # noqa: E402

PHOTO = b"\xff\xd8\xff\xe0 fake jpeg bytes for the test \xff\xd9"
db = Database.configure(DB_SETTINGS)
try:
    db.connect()
    AVAILABLE = True
except DatabaseError:
    AVAILABLE = False


@unittest.skipUnless(AVAILABLE, "PostgreSQL / road_safety_db is not reachable")
class TestPhotos(unittest.TestCase):
    def test_driver_photo_saved_and_read_back(self):
        repo = DriverRepository(db)
        driver = Driver(national_id="SL-PH-001", first_name="photo", last_name="tester", date_of_birth=date(1995, 5, 5),
                        gender="F", district_id=1)
        repo.insert(driver, photo=PHOTO)
        self.assertEqual(repo.get_photo(driver.id), PHOTO)
        listed = repo.get(driver.id)
        self.assertTrue(listed.to_dict()["has_photo"])            # the list shows Yes/No, never the bytes

    def test_update_only_writes_a_new_photo(self):
        repo = DriverRepository(db)
        driver = Driver(national_id="SL-PH-002", first_name="no", last_name="photo", date_of_birth=date(1995, 5, 5),
                        gender="M", district_id=1)
        repo.insert(driver)
        self.assertIsNone(repo.get_photo(driver.id))
        repo.update(driver, photo=PHOTO)
        self.assertEqual(repo.get_photo(driver.id), PHOTO)
        driver.phone = "+23277000111"
        repo.update(driver)                                      # no photo argument: the photo stays
        self.assertEqual(repo.get_photo(driver.id), PHOTO)

    def test_vehicle_photo(self):
        repo = VehicleRepository(db)
        vehicle = Vehicle(plate_number="PH 1234", chassis_number="PHOTOCHASSIS1", owner_id=1, type_id=3, make="Toyota",
                          model="Corolla", manufacture_year=2018)
        repo.insert(vehicle, photo=PHOTO)
        self.assertEqual(repo.get_photo(vehicle.id), PHOTO)

    def test_license_and_photo_saved_together(self):
        repo = LicenseRepository(db)
        pair = db.fetch_one(
            "SELECT a.driver_id, a.category_id FROM driving_tests a JOIN driving_tests b "
            "ON b.driver_id = a.driver_id AND b.category_id = a.category_id "
            "WHERE a.test_type = 'Theory' AND b.test_type = 'Practical' AND a.passed AND b.passed "
            "AND NOT EXISTS (SELECT 1 FROM driving_licenses l WHERE l.driver_id = a.driver_id "
            "AND l.category_id = a.category_id AND l.status IN ('Active', 'Suspended')) LIMIT 1")
        if pair is None:
            self.skipTest("no driver is eligible for a new license (rebuild the database)")
        license_ = DrivingLicense(driver_id=pair["driver_id"], category_id=pair["category_id"], issued_by=1,
                                  payment_method="Cash")
        repo.insert(license_, photo=PHOTO)
        self.assertEqual(repo.get_photo(license_.id), PHOTO)

    def test_oversized_photo_refused_by_database(self):
        repo = DriverRepository(db)
        driver = Driver(national_id="SL-PH-003", first_name="big", last_name="photo", date_of_birth=date(1995, 5, 5),
                        gender="M", district_id=1)
        with self.assertRaises(DatabaseError):
            repo.insert(driver, photo=b"x" * 3_100_000)

    def test_audit_log_does_not_keep_the_photo(self):
        row = db.fetch_one("SELECT COUNT(*) AS n FROM audit_log WHERE new_data ? 'photo' OR old_data ? 'photo'")
        self.assertEqual(row["n"], 0)

    def test_report_lists_records_without_photo(self):
        headers, rows = ReportRepository(db).run("Records without a photo")
        self.assertEqual(headers, ["record", "reference", "name"])
        self.assertGreater(len(rows), 0)


if __name__ == "__main__":
    unittest.main()
