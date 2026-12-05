"""Permits and licenses.

        BaseEntity (abstract)           Auditable (mixin)
              |                              |
           Permit (abstract) ------------+   |
            /        \\                    \\  |
   DrivingLicense   VehiclePermit  <- each inherits from Permit AND Auditable
                                      (MULTIPLE inheritance)

calculate_fee() is abstract: every subclass implements it differently, so a
list of mixed permits can be processed in ONE loop (polymorphism).
"""
import calendar
from abc import abstractmethod
from datetime import date
from decimal import Decimal

from .base import BaseEntity
from .constants import (CURRENCY, EXPIRY_WARNING_DAYS, LICENSE_STATUSES, PERMIT_STATUSES, Money)
from .errors import ValidationError
from .mixins import Auditable


class Permit(BaseEntity):
    """Abstract parent of every document issued by the Authority."""

    VALID_STATUSES = ("Active",)          # overridden by the subclasses
    KIND = "Permit"

    def __init__(self, entity_id=None, number="", issue_date=None, expiry_date=None,
                 status="Active", issued_by=None, **extra):
        super().__init__(entity_id, **extra)
        self._number = number
        self._issue_date = self.to_date(issue_date, "Issue date") if issue_date else date.today()
        self._expiry_date = self.to_date(expiry_date, "Expiry date") if expiry_date else None
        self._status = "Active"
        self.status = status
        self.issued_by = issued_by

    @property
    def number(self):
        return self._number

    @property
    def issue_date(self):
        return self._issue_date

    @property
    def expiry_date(self):
        return self._expiry_date

    @property
    def status(self):
        return self._status

    @status.setter
    def status(self, value):
        if value not in self.VALID_STATUSES:
            raise ValidationError(f"{self.KIND} status must be one of: {', '.join(self.VALID_STATUSES)}.")
        self._status = value

    # --- shared behaviour ----------------------------------------------------
    def days_left(self):
        return (self._expiry_date - date.today()).days if self._expiry_date else None

    def is_valid(self):
        left = self.days_left()
        return self._status == "Active" and left is not None and left >= 0

    def needs_renewal(self, window=EXPIRY_WARNING_DAYS):
        left = self.days_left()
        return self._status == "Active" and left is not None and left <= window

    @staticmethod
    def add_months(start, months):
        """STATIC method: add calendar months to a date (31 Jan + 1 month = 28/29 Feb)."""
        index = start.month - 1 + months
        year, month = start.year + index // 12, index % 12 + 1
        return date(year, month, min(start.day, calendar.monthrange(year, month)[1]))

    # --- abstract: each kind of permit must define these ------------------------
    @abstractmethod
    def calculate_fee(self):
        """Return the fee as Money(amount, currency)."""

    @abstractmethod
    def holder_label(self):
        """Who / what the document belongs to."""

    def describe(self):
        state = "valid" if self.is_valid() else self._status.lower()
        return f"{self.KIND} {self._number} for {self.holder_label()} ({state})"

    def validate(self):
        pass


class DrivingLicense(Permit, Auditable):
    KIND = "Driving license"
    VALID_STATUSES = LICENSE_STATUSES

    def __init__(self, entity_id=None, driver_id=None, category_id=None, license_number="",
                 issue_date=None, expiry_date=None, status="Active", issued_by=None,
                 payment_method="Cash", **extra):
        super().__init__(entity_id, license_number, issue_date, expiry_date, status, issued_by, **extra)
        self._init_audit()
        self.driver_id = driver_id
        self.category_id = category_id
        self.payment_method = payment_method

    def calculate_fee(self):
        return Money(Decimal(str(self.extra("fee", 0) or 0)), CURRENCY)

    def holder_label(self):
        return self.extra("driver_name", f"driver #{self.driver_id}")

    def suspend(self):
        self.status = "Suspended"
        self.record_change("Suspended")

    def revoke(self):
        self.status = "Revoked"
        self.record_change("Revoked")

    def validate(self):
        if not self.driver_id:
            raise ValidationError("Please choose the driver.")
        if not self.category_id:
            raise ValidationError("Please choose the license category.")

    def to_db(self):
        return {"driver_id": self.driver_id, "category_id": self.category_id,
                "status": self._status, "issued_by": self.issued_by}

    def to_dict(self):
        return self._with_extra({
            "license_id": self.id, "license_number": self._number, "driver_id": self.driver_id,
            "category_id": self.category_id, "issue_date": self._issue_date,
            "expiry_date": self._expiry_date, "status": self._status,
            "days_to_expiry": self.days_left(), "is_valid": self.is_valid()})

    @classmethod
    def from_row(cls, row):
        known = ("license_id", "driver_id", "category_id", "license_number", "issue_date",
                 "expiry_date", "status", "issued_by", "payment_method")
        return cls(entity_id=row.get("license_id"), driver_id=row.get("driver_id"),
                   category_id=row.get("category_id"), license_number=row.get("license_number", ""),
                   issue_date=row.get("issue_date"), expiry_date=row.get("expiry_date"),
                   status=row.get("status", "Active"), issued_by=row.get("issued_by"),
                   payment_method=row.get("payment_method", "Cash"),
                   **cls.split_extra(row, known))


class VehiclePermit(Permit, Auditable):
    KIND = "Vehicle permit"
    VALID_STATUSES = PERMIT_STATUSES

    def __init__(self, entity_id=None, vehicle_id=None, permit_type_id=None, permit_number="",
                 issue_date=None, expiry_date=None, status="Active", issued_by=None,
                 payment_method="Cash", **extra):
        super().__init__(entity_id, permit_number, issue_date, expiry_date, status, issued_by, **extra)
        self._init_audit()
        self.vehicle_id = vehicle_id
        self.permit_type_id = permit_type_id
        self.payment_method = payment_method

    def calculate_fee(self):
        return Money(Decimal(str(self.extra("fee", 0) or 0)), CURRENCY)

    def holder_label(self):
        return f"vehicle {self.extra('plate_number', '#' + str(self.vehicle_id))}"

    def validate(self):
        if not self.vehicle_id:
            raise ValidationError("Please choose the vehicle.")
        if not self.permit_type_id:
            raise ValidationError("Please choose the permit type.")

    def to_db(self):
        return {"vehicle_id": self.vehicle_id, "permit_type_id": self.permit_type_id,
                "status": self._status, "issued_by": self.issued_by}

    def to_dict(self):
        return self._with_extra({
            "permit_id": self.id, "permit_number": self._number, "vehicle_id": self.vehicle_id,
            "permit_type_id": self.permit_type_id, "issue_date": self._issue_date,
            "expiry_date": self._expiry_date, "status": self._status,
            "days_to_expiry": self.days_left()})

    @classmethod
    def from_row(cls, row):
        known = ("permit_id", "vehicle_id", "permit_type_id", "permit_number", "issue_date",
                 "expiry_date", "status", "issued_by", "payment_method")
        return cls(entity_id=row.get("permit_id"), vehicle_id=row.get("vehicle_id"),
                   permit_type_id=row.get("permit_type_id"), permit_number=row.get("permit_number", ""),
                   issue_date=row.get("issue_date"), expiry_date=row.get("expiry_date"),
                   status=row.get("status", "Active"), issued_by=row.get("issued_by"),
                   payment_method=row.get("payment_method", "Cash"),
                   **cls.split_extra(row, known))
