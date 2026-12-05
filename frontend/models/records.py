"""Fines, payments, driving tests and inspections."""
from datetime import date
from decimal import Decimal

from .base import BaseEntity
from .constants import (CURRENCY, FINE_STATUSES, INSPECTION_RESULTS, PASS_MARK, TEST_TYPES, Money)
from .errors import RSAError, ValidationError


class Fine(BaseEntity):
    def __init__(self, entity_id=None, driver_id=None, vehicle_id=None, violation_id=None,
                 officer_id=None, location="", status="Unpaid", ticket_number="", amount=None,
                 demerit_points=None, due_date=None, issued_at=None, paid_at=None, **extra):
        super().__init__(entity_id, **extra)
        self.driver_id, self.vehicle_id, self.violation_id = driver_id, vehicle_id, violation_id
        self.officer_id = officer_id
        self.location = location
        self.status = status
        self.ticket_number = ticket_number
        self.amount = None if amount is None else Decimal(str(amount))
        self.demerit_points = demerit_points
        self.due_date = self.to_date(due_date, "Due date") if due_date else None
        self.issued_at, self.paid_at = issued_at, paid_at

    @property
    def location(self):
        return self._location

    @location.setter
    def location(self, value):
        self._location = self.clean_text(value, "Location", required=False, max_len=100)

    @property
    def status(self):
        return self._status

    @status.setter
    def status(self, value):
        if value not in FINE_STATUSES:
            raise ValidationError(f"Fine status must be one of: {', '.join(FINE_STATUSES)}.")
        self._status = value

    def is_overdue(self):
        return self._status in ("Unpaid", "Overdue") and self.due_date is not None and self.due_date < date.today()

    def amount_due(self):
        return Money(self.amount or Decimal(0), CURRENCY)

    def validate(self):
        for value, label in ((self.driver_id, "driver"), (self.vehicle_id, "vehicle"),
                             (self.violation_id, "violation")):
            if not value:
                raise ValidationError(f"Please choose the {label}.")

    def to_db(self):
        return {"driver_id": self.driver_id, "vehicle_id": self.vehicle_id,
                "violation_id": self.violation_id, "officer_id": self.officer_id,
                "location": self._location or None, "status": self._status}

    def to_dict(self):
        return self._with_extra({
            "fine_id": self.id, "ticket_number": self.ticket_number, "driver_id": self.driver_id,
            "vehicle_id": self.vehicle_id, "violation_id": self.violation_id, "location": self._location,
            "status": self._status, "amount": self.amount, "demerit_points": self.demerit_points,
            "due_date": self.due_date})

    def describe(self):
        return f"Ticket {self.ticket_number or '(new)'} - {self.extra('violation', 'violation')} ({self._status})"

    @classmethod
    def from_row(cls, row):
        known = ("fine_id", "driver_id", "vehicle_id", "violation_id", "officer_id", "location", "status",
                 "ticket_number", "amount", "demerit_points", "due_date", "issued_at", "paid_at")
        data = {k: row.get(k) for k in known if k in row and k != "fine_id"}
        if data.get("status") is None:
            data.pop("status", None)
        return cls(entity_id=row.get("fine_id"), **data, **cls.split_extra(row, known))


class Payment(BaseEntity):
    """Read-only ledger entry: payments can be created only by stored procedures."""

    def __init__(self, entity_id=None, receipt_number="", amount=0, method="", payment_type="", **extra):
        super().__init__(entity_id, **extra)
        self.receipt_number, self.method, self.payment_type = receipt_number, method, payment_type
        self.amount = Decimal(str(amount))

    def validate(self):
        raise RSAError("Payments are created by the system and cannot be edited.")

    def to_db(self):
        raise RSAError("Payments are a permanent ledger and cannot be written directly.")

    def to_dict(self):
        return self._with_extra({"payment_id": self.id, "receipt_number": self.receipt_number,
                                 "payment_type": self.payment_type, "amount": self.amount,
                                 "method": self.method})

    def describe(self):
        return f"Receipt {self.receipt_number}: {self.amount} ({self.payment_type})"

    @classmethod
    def from_row(cls, row):
        known = ("payment_id", "receipt_number", "amount", "method", "payment_type")
        return cls(entity_id=row.get("payment_id"), receipt_number=row.get("receipt_number", ""),
                   amount=row.get("amount", 0), method=row.get("method", ""),
                   payment_type=row.get("payment_type", ""), **cls.split_extra(row, known))


class DrivingTest(BaseEntity):
    def __init__(self, entity_id=None, driver_id=None, category_id=None, test_type="Theory",
                 test_date=None, score=0, examiner_id=None, **extra):
        super().__init__(entity_id, **extra)
        self.driver_id, self.category_id, self.examiner_id = driver_id, category_id, examiner_id
        self.test_type = test_type
        self.test_date = self.to_date(test_date, "Test date") if test_date else date.today()
        self.score = score

    @property
    def test_type(self):
        return self._type

    @test_type.setter
    def test_type(self, value):
        if value not in TEST_TYPES:
            raise ValidationError("Test type must be Theory or Practical.")
        self._type = value

    @property
    def score(self):
        return self._score

    @score.setter
    def score(self, value):
        try:
            number = int(value)
        except (TypeError, ValueError):
            raise ValidationError("Score must be a whole number.") from None
        if not 0 <= number <= 100:
            raise ValidationError("Score must be between 0 and 100.")
        self._score = number

    @property
    def passed(self):
        return self._score >= PASS_MARK

    def validate(self):
        if not (self.driver_id and self.category_id):
            raise ValidationError("Please choose the driver and the category.")

    def to_db(self):
        return {"driver_id": self.driver_id, "category_id": self.category_id, "test_type": self._type,
                "test_date": self.test_date, "score": self._score, "examiner_id": self.examiner_id}

    def to_dict(self):
        return self._with_extra({"test_id": self.id, "driver_id": self.driver_id,
                                 "category_id": self.category_id, "test_type": self._type,
                                 "test_date": self.test_date, "score": self._score, "passed": self.passed})

    def describe(self):
        return f"{self._type} test, score {self._score} ({'PASS' if self.passed else 'FAIL'})"

    @classmethod
    def from_row(cls, row):
        known = ("test_id", "driver_id", "category_id", "test_type", "test_date", "score", "examiner_id", "passed")
        return cls(entity_id=row.get("test_id"), driver_id=row.get("driver_id"),
                   category_id=row.get("category_id"), test_type=row.get("test_type", "Theory"),
                   test_date=row.get("test_date"), score=row.get("score", 0),
                   examiner_id=row.get("examiner_id"), **cls.split_extra(row, known))


class Inspection(BaseEntity):
    def __init__(self, entity_id=None, vehicle_id=None, inspector_id=None, inspection_date=None,
                 result="Pass", odometer_km=None, remarks="", **extra):
        super().__init__(entity_id, **extra)
        self.vehicle_id, self.inspector_id = vehicle_id, inspector_id
        self.inspection_date = self.to_date(inspection_date, "Inspection date") if inspection_date else date.today()
        self.result = result
        self.odometer_km = odometer_km
        self.remarks = self.clean_text(remarks, "Remarks", required=False, max_len=200)

    @property
    def result(self):
        return self._result

    @result.setter
    def result(self, value):
        if value not in INSPECTION_RESULTS:
            raise ValidationError("Result must be Pass, Fail or Conditional.")
        self._result = value

    @property
    def odometer_km(self):
        return self._odo

    @odometer_km.setter
    def odometer_km(self, value):
        if value in (None, ""):
            self._odo = None
            return
        try:
            number = int(value)
        except (TypeError, ValueError):
            raise ValidationError("Odometer must be a whole number of kilometres.") from None
        if number < 0:
            raise ValidationError("Odometer cannot be negative.")
        self._odo = number

    def validate(self):
        if not self.vehicle_id:
            raise ValidationError("Please choose the vehicle.")

    def to_db(self):
        return {"vehicle_id": self.vehicle_id, "inspector_id": self.inspector_id,
                "inspection_date": self.inspection_date, "result": self._result,
                "odometer_km": self._odo, "remarks": self.remarks or None}

    def to_dict(self):
        return self._with_extra({"inspection_id": self.id, "vehicle_id": self.vehicle_id,
                                 "inspection_date": self.inspection_date, "result": self._result,
                                 "odometer_km": self._odo, "remarks": self.remarks})

    def describe(self):
        return f"Inspection on {self.inspection_date}: {self._result}"

    @classmethod
    def from_row(cls, row):
        known = ("inspection_id", "vehicle_id", "inspector_id", "inspection_date", "result", "odometer_km", "remarks")
        return cls(entity_id=row.get("inspection_id"), vehicle_id=row.get("vehicle_id"),
                   inspector_id=row.get("inspector_id"), inspection_date=row.get("inspection_date"),
                   result=row.get("result", "Pass"), odometer_km=row.get("odometer_km"),
                   remarks=row.get("remarks") or "", **cls.split_extra(row, known))
