"""Unit tests for the OOP layer. No database needed.   Run:  python -m unittest discover -s tests -v"""
import os
import sys
import unittest
from datetime import date, timedelta
from decimal import Decimal

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from models import (BaseEntity, Driver, DrivingLicense, DrivingTest, Fine, Officer, Permit,        # noqa: E402
                    Person, ValidationError, Vehicle, VehiclePermit)
from services.registry import Registry                                                            # noqa: E402


def make_driver(**kw):
    data = dict(entity_id=1, national_id="SL-1", first_name="aminata", last_name="KAMARA",
                date_of_birth="1990-05-01", gender="F", district_id=1)
    data.update(kw)
    return Driver(**data)


class TestEncapsulation(unittest.TestCase):
    def test_setters_clean_and_validate(self):
        d = make_driver(phone="+23276123456", email="A@B.sl")
        self.assertEqual(d.full_name, "Aminata Kamara")
        self.assertEqual(d.email, "a@b.sl")
        with self.assertRaises(ValidationError):
            d.phone = "abc"
        with self.assertRaises(ValidationError):
            d.email = "not-an-email"
        with self.assertRaises(ValidationError):
            d.gender = "X"

    def test_password_is_write_only(self):
        o = Officer(badge_number="B1", full_name="Z Z", username="z", password="secret1")
        with self.assertRaises(AttributeError):
            _ = o.password
        with self.assertRaises(ValidationError):
            o.password = "123"

    def test_vehicle_plate_normalised(self):
        v = Vehicle(plate_number=" abc 1234 ", chassis_number="ch1", make="Toyota", model="Corolla",
                    manufacture_year=2018)
        self.assertEqual(v.plate_number, "ABC 1234")
        with self.assertRaises(ValidationError):
            v.plate_number = "12-ABC"
        with self.assertRaises(ValidationError):
            v.manufacture_year = 1900


class TestInheritanceAndPolymorphism(unittest.TestCase):
    def test_abstract_classes_cannot_be_created(self):
        for cls in (BaseEntity, Person, Permit):
            with self.assertRaises(TypeError):
                cls()

    def test_single_and_hierarchical_inheritance(self):
        self.assertTrue(issubclass(Driver, Person) and issubclass(Officer, Person))
        self.assertTrue(issubclass(Person, BaseEntity))

    def test_multiple_inheritance_and_mro(self):
        lic = DrivingLicense(driver_id=1, category_id=1)
        names = [c.__name__ for c in DrivingLicense.__mro__]
        self.assertLess(names.index("Permit"), names.index("Auditable"))
        lic.suspend()
        self.assertEqual(lic.status, "Suspended")
        self.assertEqual(lic.history[-1][1], "Suspended")

    def test_polymorphic_fee_and_describe(self):
        lic = DrivingLicense(license_number="DL-1", driver_id=1, category_id=2, fee=300, driver_name="A B",
                             expiry_date=date.today() + timedelta(days=100))
        perm = VehiclePermit(permit_number="VP-1", vehicle_id=2, permit_type_id=1, fee=250, plate_number="ABC 123",
                             expiry_date=date.today() + timedelta(days=5))
        docs = [lic, perm]                                        # different classes, ONE loop
        self.assertEqual([p.calculate_fee().amount for p in docs], [Decimal(300), Decimal(250)])
        self.assertIn("A B", lic.describe())
        self.assertIn("ABC 123", perm.describe())
        self.assertFalse(lic.needs_renewal())
        self.assertTrue(perm.needs_renewal())

    def test_overridden_describe(self):
        self.assertTrue(make_driver().describe().startswith("Driver Aminata"))
        o = Officer(badge_number="B", full_name="Sorie T", role="Examiner", username="s", password="secret1")
        self.assertEqual(o.describe(), "Examiner: Sorie T")


class TestBusinessRules(unittest.TestCase):
    def test_driver_must_be_16(self):
        young = make_driver(date_of_birth=date.today() - timedelta(days=365 * 12))
        with self.assertRaises(ValidationError):
            young.validate()

    def test_test_pass_mark(self):
        self.assertTrue(DrivingTest(score=50).passed)
        self.assertFalse(DrivingTest(score=49).passed)
        with self.assertRaises(ValidationError):
            DrivingTest(score=101)

    def test_expired_license_not_valid(self):
        lic = DrivingLicense(expiry_date=date.today() - timedelta(days=1), status="Active")
        self.assertFalse(lic.is_valid())

    def test_fine_overdue(self):
        f = Fine(due_date=date.today() - timedelta(days=3), status="Unpaid")
        self.assertTrue(f.is_overdue())

    def test_roles(self):
        clerk = Officer(badge_number="B", full_name="C C", role="Licensing Clerk", username="c", password="secret1")
        self.assertEqual(clerk.access_level("licenses"), "rw")
        self.assertEqual(clerk.access_level("payments"), "ro")
        self.assertIsNone(clerk.access_level("officers"))
        admin = Officer(badge_number="B", full_name="A A", role="Admin", username="a", password="secret1")
        self.assertEqual(admin.access_level("officers"), "rw")

    def test_class_and_static_methods(self):
        before = Driver.instances_created()
        make_driver()
        self.assertEqual(Driver.instances_created(), before + 1)
        self.assertEqual(Permit.add_months(date(2024, 1, 31), 1), date(2024, 2, 29))
        self.assertEqual(Driver.age_on(date(2000, 6, 15), date(2020, 6, 14)), 19)


class TestRegistry(unittest.TestCase):
    def setUp(self):
        self.reg = Registry("drivers")
        self.reg.load([make_driver(entity_id=1), make_driver(entity_id=2, first_name="musa", gender="M")])

    def test_add_update_delete_display(self):
        self.reg.add(make_driver(entity_id=3, first_name="sahr", gender="M"))
        self.assertEqual(len(self.reg), 3)
        self.reg.update(make_driver(entity_id=3, first_name="brima", gender="M"))
        self.assertEqual(self.reg.get(3).first_name, "Brima")
        self.reg.delete(3)
        self.assertNotIn(3, self.reg)
        rows = self.reg.display(("driver_id", "full_name"))
        self.assertIsInstance(rows[0], tuple)

    def test_search_group_count(self):
        self.assertEqual(len(self.reg.search("musa")), 1)
        self.assertEqual(sorted(self.reg.group_by(lambda d: d.gender)), ["F", "M"])
        self.assertEqual(self.reg.count_by(lambda d: d.gender)["F"], 1)


if __name__ == "__main__":
    unittest.main()
