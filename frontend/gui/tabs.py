"""Concrete tabs.  Each one is a few lines: a repository, form fields and table columns."""
from datetime import date

from PyQt6.QtWidgets import QMessageBox

from database.repositories import (DriverRepository, FineRepository, InspectionRepository, LicenseRepository,
                                   LookupRepository, OfficerRepository, PaymentRepository, PermitRepository,
                                   TestRepository, VehicleRepository)
from models import (FINE_STATUSES, LICENSE_STATUSES, PAYMENT_METHODS, PERMIT_STATUSES, TEST_TYPES,
                    INSPECTION_RESULTS, VEHICLE_STATUSES)
from models.errors import DatabaseError, ValidationError
from services.session import Session

from .crud_tab import CrudTab, choose_payment_method
from .photo import show_license_card
from .widgets import FieldSpec


def pairs(values):
    """('A','B') -> [('A','A'), ('B','B')] for combo boxes."""
    return [(v, v) for v in values]


class DriversTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("national_id", "National ID", placeholder="e.g. SL-12345678"),
            FieldSpec("first_name", "First name"),
            FieldSpec("last_name", "Last name"),
            FieldSpec("date_of_birth", "Date of birth", "date", default=date(2000, 1, 1)),
            FieldSpec("gender", "Gender", "choice", choices=[("M", "Male"), ("F", "Female")]),
            FieldSpec("phone", "Phone", required=False, placeholder="+23276123456"),
            FieldSpec("email", "E-mail", required=False),
            FieldSpec("address", "Address", required=False),
            FieldSpec("district_id", "District", "choice", choices=look.districts),
            FieldSpec("is_active", "Active", "check"),
            FieldSpec("photo", "Driver photo (face)", "photo"),
        ]
        columns = [("ID", "driver_id"), ("National ID", "national_id"), ("Name", "full_name"), ("Age", "age"),
                   ("Phone", "phone"), ("District", "district_name"), ("Photo", "has_photo"), ("Active", "is_active")]
        super().__init__("Drivers", "drivers", DriverRepository(db), fields, columns)


class VehiclesTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("plate_number", "Plate number", placeholder="ABC 1234"),
            FieldSpec("chassis_number", "Chassis number"),
            FieldSpec("owner_id", "Owner", "choice", choices=look.drivers),
            FieldSpec("type_id", "Vehicle type", "choice", choices=look.vehicle_types),
            FieldSpec("make", "Make"),
            FieldSpec("model", "Model"),
            FieldSpec("manufacture_year", "Year", "int", minimum=1950, maximum=date.today().year + 1,
                      default=2015),
            FieldSpec("color", "Colour", required=False),
            FieldSpec("status", "Status", "choice", choices=pairs(VEHICLE_STATUSES), default="Active"),
            FieldSpec("photo", "Vehicle photo", "photo"),
        ]
        columns = [("ID", "vehicle_id"), ("Plate", "plate_number"), ("Make", "make"), ("Model", "model"),
                   ("Year", "manufacture_year"), ("Type", "vehicle_type"), ("Owner", "owner_name"),
                   ("Status", "status"), ("Photo", "has_photo"), ("Last inspection", "last_inspection_result")]
        super().__init__("Vehicles", "vehicles", VehicleRepository(db), fields, columns)


class LicensesTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("driver_id", "Driver", "choice", choices=look.drivers, insert_only=True),
            FieldSpec("category_id", "Category", "choice", choices=look.categories, insert_only=True),
            FieldSpec("payment_method", "Paid by", "choice", choices=pairs(PAYMENT_METHODS), default="Cash",
                      insert_only=True),
            FieldSpec("status", "Status", "choice", choices=pairs(LICENSE_STATUSES), default="Active"),
            FieldSpec("photo", "Holder photo (printed on the license)", "photo"),
        ]
        columns = [("License no.", "license_number"), ("Driver", "driver_name"), ("Cat.", "category_code"),
                   ("Issued", "issue_date"), ("Expires", "expiry_date"), ("Days left", "days_to_expiry"),
                   ("Photo", "has_photo"), ("Status", "status")]
        super().__init__("Licenses", "licenses", LicenseRepository(db), fields, columns, officer_field="issued_by")
        self.drivers = DriverRepository(db)
        # choosing a driver loads that driver's registration photo, so the license shows the right person
        self.form.widget("driver_id").currentIndexChanged.connect(self._driver_changed)

    def _driver_changed(self, *_):
        if self.selected_id is not None:                  # an existing license keeps its own photo
            return
        driver_id = self.form.widget("driver_id").currentData()
        picker = self.form.photo_picker()
        if driver_id and picker is not None:
            try:
                picker.set_photo(self.drivers.get_photo(driver_id), changed=True)
            except DatabaseError as exc:
                self._error(str(exc))

    def check_photo(self):
        if not self.current_photo():
            raise ValidationError("This driver has no registered photo. Open the Drivers tab and add one, or press "
                                  "'Take photo' / 'Choose file' here. A license must show the holder's face.")

    def extra_actions(self):
        return [("Renew selected", self.renew_selected), ("View license card", self.view_card)]

    def view_card(self):
        if self.selected_id is None:
            QMessageBox.information(self, "License card", "Select a license in the table first.")
            return
        show_license_card(self, self.registry.get(self.selected_id).to_dict(), self.repo.get_photo(self.selected_id))

    def renew_selected(self):
        if self.selected_id is None:
            QMessageBox.information(self, "Renew", "Select a license in the table first.")
            return
        method = choose_payment_method(self)
        if method is None:
            return
        self._run(lambda: self._renew(method), "The license was renewed and the payment recorded.")

    def _renew(self, method):
        new_expiry = self.repo.renew(self.selected_id, Session.officer_id(), method)
        self.last_expiry = new_expiry


class PermitsTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("vehicle_id", "Vehicle", "choice", choices=look.vehicles, insert_only=True),
            FieldSpec("permit_type_id", "Permit type", "choice", choices=look.permit_types, insert_only=True),
            FieldSpec("payment_method", "Paid by", "choice", choices=pairs(PAYMENT_METHODS), default="Cash",
                      insert_only=True),
            FieldSpec("status", "Status", "choice", choices=pairs(PERMIT_STATUSES), default="Active"),
        ]
        columns = [("Permit no.", "permit_number"), ("Vehicle", "plate_number"), ("Type", "permit_type"),
                   ("Issued", "issue_date"), ("Expires", "expiry_date"), ("Days left", "days_to_expiry"),
                   ("Status", "status")]
        super().__init__("Vehicle permits", "permits", PermitRepository(db), fields, columns, officer_field="issued_by")


class FinesTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("driver_id", "Driver", "choice", choices=look.drivers, insert_only=True),
            FieldSpec("vehicle_id", "Vehicle", "choice", choices=look.vehicles, insert_only=True),
            FieldSpec("violation_id", "Violation", "choice", choices=look.violations, insert_only=True),
            FieldSpec("location", "Location", required=False),
            FieldSpec("status", "Status", "choice", choices=pairs(("Unpaid", "Overdue", "Cancelled")),
                      default="Unpaid"),
        ]
        columns = [("Ticket", "ticket_number"), ("Driver", "driver_name"), ("Plate", "plate_number"),
                   ("Violation", "violation_code"), ("Amount (Le)", "amount"), ("Points", "demerit_points"),
                   ("Due", "due_date"), ("Status", "status")]
        super().__init__("Traffic fines", "fines", FineRepository(db), fields, columns, officer_field="officer_id")

    def extra_actions(self):
        return [("Pay selected fine", self.pay_selected)]

    def before_save(self, entity, is_new):
        if not is_new and entity.status == "Paid":
            raise ValidationError("A fine is marked Paid only by the 'Pay selected fine' button.")

    def pay_selected(self):
        if self.selected_id is None:
            QMessageBox.information(self, "Pay fine", "Select a fine in the table first.")
            return
        method = choose_payment_method(self)
        if method is None:
            return
        self._run(lambda: self.repo.pay(self.selected_id, method, Session.officer_id()),
                  "The fine was paid and a receipt was created.")


class PaymentsTab(CrudTab):
    def __init__(self, db):
        columns = [("Receipt", "receipt_number"), ("Driver", "driver_name"), ("Type", "payment_type"),
                   ("Reference", "reference"), ("Amount (Le)", "amount"), ("Method", "method"),
                   ("Paid at", "paid_at"), ("Received by", "received_by_name")]
        super().__init__("Payments", "payments", PaymentRepository(db), [], columns, allow_add=False)


class ExamTestsTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("driver_id", "Driver", "choice", choices=look.drivers, insert_only=True),
            FieldSpec("category_id", "Category", "choice", choices=look.categories),
            FieldSpec("test_type", "Test type", "choice", choices=pairs(TEST_TYPES), default="Theory"),
            FieldSpec("test_date", "Test date", "date"),
            FieldSpec("score", "Score (0-100)", "int", minimum=0, maximum=100, default=50),
        ]
        columns = [("ID", "test_id"), ("Driver", "driver_name"), ("Category", "category_code"),
                   ("Type", "test_type"), ("Date", "test_date"), ("Score", "score"), ("Passed", "passed"),
                   ("Examiner", "examiner_name")]
        super().__init__("Driving tests", "tests", TestRepository(db), fields, columns, officer_field="examiner_id")


class InspectionsTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("vehicle_id", "Vehicle", "choice", choices=look.vehicles, insert_only=True),
            FieldSpec("inspection_date", "Date", "date"),
            FieldSpec("result", "Result", "choice", choices=pairs(INSPECTION_RESULTS), default="Pass"),
            FieldSpec("odometer_km", "Odometer (km)", "optint", required=False),
            FieldSpec("remarks", "Remarks", required=False),
        ]
        columns = [("ID", "inspection_id"), ("Plate", "plate_number"), ("Date", "inspection_date"),
                   ("Result", "result"), ("Odometer", "odometer_km"), ("Inspector", "inspector_name"),
                   ("Remarks", "remarks")]
        super().__init__("Inspections", "inspections", InspectionRepository(db), fields, columns,
                         officer_field="inspector_id")


class OfficersTab(CrudTab):
    def __init__(self, db):
        look = LookupRepository(db)
        fields = [
            FieldSpec("badge_number", "Badge number", placeholder="RSA-0012"),
            FieldSpec("full_name", "Full name"),
            FieldSpec("role", "Role", "choice", choices=look.roles),
            FieldSpec("district_id", "District", "choice", choices=look.districts),
            FieldSpec("phone", "Phone", required=False),
            FieldSpec("email", "E-mail", required=False),
            FieldSpec("username", "Username"),
            FieldSpec("password", "Password", "password", required=False,
                      placeholder="new officers: required; existing: leave blank to keep"),
            FieldSpec("is_active", "Active", "check"),
        ]
        columns = [("ID", "officer_id"), ("Badge", "badge_number"), ("Name", "full_name"), ("Role", "role"),
                   ("Username", "username"), ("District", "district_name"), ("Active", "is_active")]
        super().__init__("Officers", "officers", OfficerRepository(db), fields, columns)
