"""People of the system.

            BaseEntity (abstract)
                 |
              Person (abstract)          <- SINGLE inheritance chain
              /      \\
          Driver    Officer              <- HIERARCHICAL inheritance
"""
import re
from abc import abstractmethod
from datetime import date

from .base import BaseEntity
from .constants import GENDERS, OFFICER_ROLES
from .errors import ValidationError

_PHONE_RE = re.compile(r"^\+?[0-9 ]{7,16}$")
_EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


class Person(BaseEntity):
    """Abstract person: phone and e-mail are PRIVATE and guarded by @property."""

    def __init__(self, entity_id=None, phone=None, email=None, **extra):
        super().__init__(entity_id, **extra)
        self._phone = None
        self._email = None
        self.phone = phone            # goes through the setter (validation)
        self.email = email

    @property
    def phone(self):
        return self._phone

    @phone.setter
    def phone(self, value):
        text = self.clean_text(value, "Phone", required=False)
        if text and not _PHONE_RE.match(text):
            raise ValidationError("Phone must contain 7-16 digits (e.g. +23276123456).")
        self._phone = text or None

    @property
    def email(self):
        return self._email

    @email.setter
    def email(self, value):
        text = self.clean_text(value, "E-mail", required=False).lower()
        if text and not _EMAIL_RE.match(text):
            raise ValidationError("E-mail address is not valid.")
        self._email = text or None

    @property
    @abstractmethod
    def full_name(self):
        """Every kind of person must say how its full name is built."""

    @abstractmethod
    def role_label(self):
        """'Driver', 'Admin', 'Examiner' ... (polymorphic)."""

    def describe(self):
        return f"{self.role_label()}: {self.full_name}"


class Driver(Person):
    """A citizen registered with the Authority."""

    _FIELDS = ("driver_id", "national_id", "first_name", "last_name", "date_of_birth", "gender",
               "phone", "email", "address", "district_id", "is_active", "registered_on")

    def __init__(self, entity_id=None, national_id="", first_name="", last_name="",
                 date_of_birth=None, gender="M", phone=None, email=None, address="",
                 district_id=None, is_active=True, registered_on=None, **extra):
        super().__init__(entity_id, phone, email, **extra)       # super() -> Person.__init__
        self.national_id = national_id
        self.first_name = first_name
        self.last_name = last_name
        self.date_of_birth = date_of_birth
        self.gender = gender
        self.address = address
        self.district_id = district_id
        self.is_active = bool(is_active)
        self.registered_on = registered_on

    # --- encapsulated attributes -------------------------------------------------
    @property
    def national_id(self):
        return self._national_id

    @national_id.setter
    def national_id(self, value):
        self._national_id = self.clean_text(value, "National ID", max_len=20)

    @property
    def first_name(self):
        return self._first_name

    @first_name.setter
    def first_name(self, value):
        self._first_name = self.clean_text(value, "First name", max_len=50).title()

    @property
    def last_name(self):
        return self._last_name

    @last_name.setter
    def last_name(self, value):
        self._last_name = self.clean_text(value, "Last name", max_len=50).title()

    @property
    def date_of_birth(self):
        return self._dob

    @date_of_birth.setter
    def date_of_birth(self, value):
        self._dob = self.to_date(value, "Date of birth")

    @property
    def gender(self):
        return self._gender

    @gender.setter
    def gender(self, value):
        if value not in GENDERS:
            raise ValidationError("Gender must be M or F.")
        self._gender = value

    @property
    def address(self):
        return self._address

    @address.setter
    def address(self, value):
        self._address = self.clean_text(value, "Address", required=False, max_len=150)

    @property
    def age(self):
        """Computed (read-only) property."""
        return self.age_on(self._dob, date.today())

    @staticmethod
    def age_on(birth_date, on_date):
        """STATIC method: age in whole years on a given date."""
        years = on_date.year - birth_date.year
        if (on_date.month, on_date.day) < (birth_date.month, birth_date.day):
            years -= 1
        return years

    # --- implementation of the abstract API -----------------------------------------
    @property
    def full_name(self):
        return f"{self._first_name} {self._last_name}"

    def role_label(self):
        return "Driver"

    def validate(self):
        if self.age < 16:
            raise ValidationError(f"A driver must be at least 16 years old (this person is {self.age}).")
        if not self.district_id:
            raise ValidationError("Please choose a district.")

    def to_db(self):
        return {"national_id": self._national_id, "first_name": self._first_name,
                "last_name": self._last_name, "date_of_birth": self._dob, "gender": self._gender,
                "phone": self._phone, "email": self._email, "address": self._address or None,
                "district_id": self.district_id, "is_active": self.is_active}

    def to_dict(self):
        return self._with_extra({
            "driver_id": self.id, "national_id": self._national_id, "full_name": self.full_name,
            "first_name": self._first_name, "last_name": self._last_name,
            "date_of_birth": self._dob, "age": self.age, "gender": self._gender,
            "phone": self._phone or "", "email": self._email or "", "address": self._address or "",
            "district_id": self.district_id, "is_active": self.is_active})

    def describe(self):                       # overrides Person.describe (polymorphism)
        return f"Driver {self.full_name} (ID {self._national_id}, age {self.age})"

    @classmethod
    def from_row(cls, row):
        data = {k: row.get(k) for k in cls._FIELDS if k in row}
        data["entity_id"] = data.pop("driver_id", None)
        data.setdefault("is_active", True)
        return cls(**data, **cls.split_extra(row, cls._FIELDS))


class Officer(Person):
    """RSA staff member. The role decides which parts of the program he/she may use."""

    _FIELDS = ("officer_id", "badge_number", "full_name", "role", "district_id", "phone",
               "email", "username", "is_active", "hired_date")

    # which sections each role may open: 'rw' = read/write, 'ro' = read only
    ACCESS = {
        "Admin":           {"*": "rw"},
        "Licensing Clerk": {"drivers": "rw", "vehicles": "rw", "licenses": "rw", "permits": "rw",
                            "payments": "ro", "fines": "ro", "tests": "ro", "inspections": "ro"},
        "Examiner":        {"drivers": "ro", "tests": "rw", "licenses": "ro"},
        "Inspector":       {"vehicles": "ro", "inspections": "rw", "permits": "ro"},
        "Traffic Officer": {"drivers": "ro", "vehicles": "ro", "fines": "rw", "licenses": "ro"},
    }

    def __init__(self, entity_id=None, badge_number="", full_name="", role="Licensing Clerk",
                 district_id=None, phone=None, email=None, username="", is_active=True,
                 hired_date=None, password=None, **extra):
        super().__init__(entity_id, phone, email, **extra)
        self.badge_number = badge_number
        self._full_name = self.clean_text(full_name, "Full name", max_len=100)
        self.role = role
        self.district_id = district_id
        self.username = username
        self.is_active = bool(is_active)
        self.hired_date = hired_date
        self._password = None
        if password:
            self.password = password

    @property
    def badge_number(self):
        return self._badge

    @badge_number.setter
    def badge_number(self, value):
        self._badge = self.clean_text(value, "Badge number", max_len=15)

    @property
    def role(self):
        return self._role

    @role.setter
    def role(self, value):
        if value not in OFFICER_ROLES:
            raise ValidationError("Unknown officer role.")
        self._role = value

    @property
    def username(self):
        return self._username

    @username.setter
    def username(self, value):
        self._username = self.clean_text(value, "Username", max_len=30)

    # write-only property: the password can be SET but never read back
    password = property(fset=lambda self, value: self._set_password(value))

    def _set_password(self, value):
        if len(str(value)) < 6:
            raise ValidationError("Password must have at least 6 characters.")
        self._password = str(value)

    def password_for_save(self):
        """Used by the repository only, to hash the new password inside PostgreSQL."""
        return self._password

    @property
    def full_name(self):
        return self._full_name

    def role_label(self):
        return self._role

    def access_level(self, section):
        """Return 'rw', 'ro' or None for a section such as 'fines'."""
        rules = self.ACCESS.get(self._role, {})
        return rules.get(section, rules.get("*"))

    def validate(self):
        if not self.district_id:
            raise ValidationError("Please choose a district.")
        if self.id is None and not self._password:
            raise ValidationError("A new officer needs a password.")

    def to_db(self):
        return {"badge_number": self._badge, "full_name": self._full_name, "role": self._role,
                "district_id": self.district_id, "phone": self._phone, "email": self._email,
                "username": self._username, "is_active": self.is_active}

    def to_dict(self):
        return self._with_extra({
            "officer_id": self.id, "badge_number": self._badge, "full_name": self._full_name,
            "role": self._role, "district_id": self.district_id, "phone": self._phone or "",
            "email": self._email or "", "username": self._username, "is_active": self.is_active,
            "hired_date": self.hired_date})

    @classmethod
    def from_row(cls, row):
        data = {k: row.get(k) for k in cls._FIELDS if k in row}
        data["entity_id"] = data.pop("officer_id", None)
        data.setdefault("is_active", True)
        if row.get("password"):
            data["password"] = row["password"]
        return cls(**data, **cls.split_extra(row, cls._FIELDS + ("password", "password_hash")))
