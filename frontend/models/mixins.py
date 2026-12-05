"""Mixin used for MULTIPLE inheritance (OOP 1 Task 5)."""
from datetime import datetime


class Auditable:
    """Gives an object a small in-memory change history.

    DrivingLicense and VehiclePermit inherit from BOTH Permit and Auditable.
    (The database keeps the permanent audit trail in the audit_log table.)
    """

    def _init_audit(self):
        self._history = []

    def record_change(self, message):
        if not hasattr(self, "_history"):
            self._init_audit()
        self._history.append((datetime.now().strftime("%Y-%m-%d %H:%M:%S"), message))

    @property
    def history(self):
        """Read-only copy of the history as a tuple (immutable)."""
        return tuple(getattr(self, "_history", ()))
