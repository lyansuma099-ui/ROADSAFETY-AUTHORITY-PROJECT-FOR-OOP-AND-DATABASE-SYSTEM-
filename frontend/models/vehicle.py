"""Vehicle entity."""
import re
from datetime import date

from .base import BaseEntity
from .constants import VEHICLE_STATUSES
from .errors import ValidationError

_PLATE_RE = re.compile(r"^[A-Z]{2,3}[ -]?[0-9]{3,4}$")


class Vehicle(BaseEntity):
    _FIELDS = ("vehicle_id", "plate_number", "chassis_number", "owner_id", "type_id", "make",
               "model", "manufacture_year", "color", "status", "registered_on")

    def __init__(self, entity_id=None, plate_number="", chassis_number="", owner_id=None, type_id=None,
                 make="", model="", manufacture_year=None, color="", status="Active",
                 registered_on=None, **extra):
        super().__init__(entity_id, **extra)
        self.plate_number = plate_number
        self.chassis_number = chassis_number
        self.owner_id = owner_id
        self.type_id = type_id
        self.make = make
        self.model = model
        self.manufacture_year = manufacture_year
        self.color = color
        self.status = status
        self.registered_on = registered_on

    @property
    def plate_number(self):
        return self._plate

    @plate_number.setter
    def plate_number(self, value):
        plate = self.clean_text(value, "Plate number", max_len=12).upper()
        if not _PLATE_RE.match(plate):
            raise ValidationError("Plate number must look like ABC 1234 (2-3 letters, 3-4 digits).")
        self._plate = plate

    @property
    def chassis_number(self):
        return self._chassis

    @chassis_number.setter
    def chassis_number(self, value):
        self._chassis = self.clean_text(value, "Chassis number", max_len=25).upper()

    @property
    def make(self):
        return self._make

    @make.setter
    def make(self, value):
        self._make = self.clean_text(value, "Make", max_len=40)

    @property
    def model(self):
        return self._model

    @model.setter
    def model(self, value):
        self._model = self.clean_text(value, "Model", max_len=40)

    @property
    def manufacture_year(self):
        return self._year

    @manufacture_year.setter
    def manufacture_year(self, value):
        try:
            year = int(value)
        except (TypeError, ValueError):
            raise ValidationError("Manufacture year must be a number.") from None
        if not 1950 <= year <= date.today().year + 1:
            raise ValidationError(f"Manufacture year must be between 1950 and {date.today().year + 1}.")
        self._year = year

    @property
    def color(self):
        return self._color

    @color.setter
    def color(self, value):
        self._color = self.clean_text(value, "Colour", required=False, max_len=20)

    @property
    def status(self):
        return self._status

    @status.setter
    def status(self, value):
        if value not in VEHICLE_STATUSES:
            raise ValidationError(f"Vehicle status must be one of: {', '.join(VEHICLE_STATUSES)}.")
        self._status = value

    @property
    def age_years(self):
        return date.today().year - self._year

    def validate(self):
        if not self.owner_id:
            raise ValidationError("Please choose the owner.")
        if not self.type_id:
            raise ValidationError("Please choose the vehicle type.")

    def to_db(self):
        return {"plate_number": self._plate, "chassis_number": self._chassis, "owner_id": self.owner_id,
                "type_id": self.type_id, "make": self._make, "model": self._model,
                "manufacture_year": self._year, "color": self._color or None, "status": self._status}

    def to_dict(self):
        return self._with_extra({
            "vehicle_id": self.id, "plate_number": self._plate, "chassis_number": self._chassis,
            "owner_id": self.owner_id, "type_id": self.type_id, "make": self._make, "model": self._model,
            "manufacture_year": self._year, "color": self._color, "status": self._status})

    def describe(self):
        return f"{self._plate}: {self._color} {self._make} {self._model} ({self._year})".replace("  ", " ")

    @classmethod
    def from_row(cls, row):
        data = {k: row.get(k) for k in cls._FIELDS if k in row}
        data["entity_id"] = data.pop("vehicle_id", None)
        for key in ("color", "status"):
            if data.get(key) is None:
                data.pop(key, None)
        return cls(**data, **cls.split_extra(row, cls._FIELDS))
