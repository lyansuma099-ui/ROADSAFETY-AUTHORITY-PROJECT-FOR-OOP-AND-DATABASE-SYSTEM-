"""Abstract base class shared by every entity (OOP 1 Task 6: abstract class).

BaseEntity defines WHAT every entity must be able to do (abstract methods)
and provides the shared behaviour (id handling, equality, extra display data,
instance counting).
"""
from abc import ABC, abstractmethod
from datetime import date, datetime

from .errors import ValidationError


class BaseEntity(ABC):
    # class attribute: counts the objects created per concrete class
    _instances_created = {}

    def __init__(self, entity_id=None, **extra):
        self._id = entity_id
        self._extra = dict(extra)          # read-only data coming from SQL views (e.g. names)
        cls = type(self)
        BaseEntity._instances_created[cls.__name__] = BaseEntity._instances_created.get(cls.__name__, 0) + 1

    # ------------------------------------------------------------ encapsulation
    @property
    def id(self):
        return self._id

    @id.setter
    def id(self, value):
        self._id = None if value is None else int(value)

    def extra(self, key, default=None):
        """Display-only value that came from a JOIN (e.g. 'driver_name')."""
        return self._extra.get(key, default)

    # ------------------------------------------------------------ abstract API
    @abstractmethod
    def validate(self):
        """Raise ValidationError when the object is not valid."""

    @abstractmethod
    def to_db(self):
        """Return {column_name: value} used for INSERT / UPDATE."""

    @abstractmethod
    def to_dict(self):
        """Return {key: value} used to fill tables in the GUI."""

    @abstractmethod
    def describe(self):
        """One-line human readable description (overridden = polymorphism)."""

    @classmethod
    @abstractmethod
    def from_row(cls, row):
        """Build an object from a dict (database row or form data)."""

    # ------------------------------------------------------------ class / static methods
    @classmethod
    def instances_created(cls):
        """CLASS method: how many objects of this class were created."""
        return BaseEntity._instances_created.get(cls.__name__, 0)

    @staticmethod
    def clean_text(value, field="Value", required=True, max_len=None):
        """STATIC method: trim text and check it."""
        text = "" if value is None else str(value).strip()
        if required and not text:
            raise ValidationError(f"{field} is required.")
        if max_len and len(text) > max_len:
            raise ValidationError(f"{field} must be at most {max_len} characters.")
        return text

    @staticmethod
    def to_date(value, field="Date"):
        """STATIC method: accept a date or an ISO string 'YYYY-MM-DD'."""
        if isinstance(value, datetime):
            return value.date()
        if isinstance(value, date):
            return value
        try:
            return date.fromisoformat(str(value)[:10])
        except ValueError:
            raise ValidationError(f"{field} must be a valid date (YYYY-MM-DD).") from None

    @staticmethod
    def split_extra(row, known):
        """STATIC method: columns of a row that are not model fields become 'extra' display data."""
        return {k: v for k, v in row.items() if k not in known}

    # ------------------------------------------------------------ dunder methods
    def _with_extra(self, data):
        merged = dict(self._extra)
        merged.update(data)
        return merged

    def __eq__(self, other):
        return type(self) is type(other) and self._id is not None and self._id == other._id

    def __hash__(self):
        return hash((type(self).__name__, self._id))

    def __repr__(self):
        return f"<{type(self).__name__} id={self._id}: {self.describe()}>"
