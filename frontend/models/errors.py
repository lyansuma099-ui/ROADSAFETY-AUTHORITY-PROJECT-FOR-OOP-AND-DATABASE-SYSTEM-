"""Custom exceptions used by the Road Safety Authority application."""


class RSAError(Exception):
    """Base class of every application-specific error."""


class ValidationError(RSAError):
    """Raised by a model's setters / validate() when data is invalid."""


class DatabaseError(RSAError):
    """Raised by the database layer with a clean, user-friendly message."""
