"""Holds the officer who is logged in."""


class Session:
    _officer = None

    @classmethod
    def login(cls, officer):
        cls._officer = officer

    @classmethod
    def logout(cls):
        cls._officer = None

    @classmethod
    def officer(cls):
        return cls._officer

    @classmethod
    def officer_id(cls):
        return cls._officer.id if cls._officer else None

    @classmethod
    def access(cls, section):
        """'rw', 'ro' or None for the current officer."""
        return cls._officer.access_level(section) if cls._officer else None
