"""Repositories: the ONLY place where SQL for each entity lives.

Each repository turns database rows into model objects and model objects into
INSERT / UPDATE / DELETE statements.  The GUI never writes SQL.

            BaseRepository (abstract)
   ______________|___________________________________________
   Driver  Vehicle  License  Permit  Fine  Payment  Test  Inspection  Officer
Some repositories OVERRIDE insert() to call a stored procedure instead
(polymorphism): the GUI calls repo.insert(obj) and the right thing happens.
"""
from abc import ABC, abstractmethod

from database.connection import binary
from models import (Driver, DrivingLicense, DrivingTest, Fine, Inspection, Officer, Payment,
                    Vehicle, VehiclePermit)
from models.errors import DatabaseError


class BaseRepository(ABC):
    TABLE = ""
    PK = ""
    MODEL = None
    LIST_SQL = ""             # SELECT used to display records (a table or a view)
    SEARCH = ()               # columns of LIST_SQL searched by the search box
    INSERT_COLS = None        # None = every column returned by model.to_db()
    UPDATE_COLS = None
    CAN_DELETE = True
    HAS_PHOTO = False         # True when the table has a 'photo' BYTEA column (drivers, vehicles, licenses)

    def __init__(self, db):
        self.db = db

    # ---------------------------------------------------------------- READ
    def list_all(self, search=""):
        sql = f"SELECT * FROM ({self.LIST_SQL}) AS t"
        params = []
        if search.strip():
            columns = ", ".join(f"t.{c}::text" for c in self.SEARCH)
            sql += f" WHERE concat_ws(' ', {columns}) ILIKE %s"
            params.append(f"%{search.strip()}%")
        sql += f" ORDER BY t.{self.PK}"
        return [self.MODEL.from_row(row) for row in self.db.fetch_all(sql, params)]

    def get(self, entity_id):
        row = self.db.fetch_one(f"SELECT * FROM ({self.LIST_SQL}) AS t WHERE t.{self.PK} = %s", (entity_id,))
        return self.MODEL.from_row(row) if row else None

    # ---------------------------------------------------------------- CREATE
    def insert(self, entity, photo=None):
        data = entity.to_db()
        cols = list(self.INSERT_COLS or data.keys())
        values = [data[c] for c in cols]
        if photo is not None and self.HAS_PHOTO:
            cols.append("photo")
            values.append(binary(photo))
        sql = (f"INSERT INTO {self.TABLE} ({', '.join(cols)}) "
               f"VALUES ({', '.join(['%s'] * len(cols))}) RETURNING {self.PK}")
        row = self.db.execute(sql, values)
        entity.id = row[self.PK]
        return entity.id

    # ---------------------------------------------------------------- UPDATE
    def update(self, entity, photo=None):
        data = entity.to_db()
        cols = list(self.UPDATE_COLS or data.keys())
        values = [data[c] for c in cols]
        if photo is not None and self.HAS_PHOTO:
            cols.append("photo")
            values.append(binary(photo))
        sql = f"UPDATE {self.TABLE} SET {', '.join(c + ' = %s' for c in cols)} WHERE {self.PK} = %s"
        self.db.execute(sql, values + [entity.id])

    # ---------------------------------------------------------------- PHOTO
    def get_photo(self, entity_id):
        """The stored JPEG (bytes) of a record, or None."""
        if not self.HAS_PHOTO:
            return None
        row = self.db.fetch_one(f"SELECT photo FROM {self.TABLE} WHERE {self.PK} = %s", (entity_id,))
        return bytes(row["photo"]) if row and row["photo"] is not None else None

    # ---------------------------------------------------------------- DELETE
    def delete(self, entity_id):
        if not self.CAN_DELETE:
            raise DatabaseError("Records of this type cannot be deleted. Change the status instead.")
        self.db.execute(f"DELETE FROM {self.TABLE} WHERE {self.PK} = %s", (entity_id,))


class DriverRepository(BaseRepository):
    TABLE, PK, MODEL = "drivers", "driver_id", Driver
    HAS_PHOTO = True
    # the photo itself is NOT selected (it is big); has_photo tells the table whether one exists
    LIST_SQL = ("SELECT d.driver_id, d.national_id, d.first_name, d.last_name, d.date_of_birth, d.gender, d.phone, "
                "d.email, d.address, d.district_id, d.registered_on, d.is_active, (d.photo IS NOT NULL) AS has_photo, "
                "dist.name AS district_name FROM drivers d "
                "JOIN districts dist ON dist.district_id = d.district_id")
    SEARCH = ("national_id", "first_name", "last_name", "phone", "district_name")


class VehicleRepository(BaseRepository):
    TABLE, PK, MODEL = "vehicles", "vehicle_id", Vehicle
    HAS_PHOTO = True
    LIST_SQL = "SELECT * FROM v_vehicle_details"
    SEARCH = ("plate_number", "make", "model", "owner_name", "vehicle_type", "status")


class LicenseRepository(BaseRepository):
    TABLE, PK, MODEL = "driving_licenses", "license_id", DrivingLicense
    HAS_PHOTO = True
    LIST_SQL = "SELECT * FROM v_license_details"
    SEARCH = ("license_number", "driver_name", "national_id", "category_code", "status")
    UPDATE_COLS = ("status",)
    CAN_DELETE = False

    def insert(self, entity, photo=None):          # overrides: uses the stored procedure
        # procedure + photo run in ONE transaction: if either fails nothing is saved
        with self.db.cursor() as cur:
            cur.execute("CALL sp_issue_license(%s, %s, %s, %s, NULL)",
                        (entity.driver_id, entity.category_id, entity.issued_by, entity.payment_method))
            entity.id = dict(cur.fetchone())["p_license_id"]
            if photo is not None:
                cur.execute("UPDATE driving_licenses SET photo = %s WHERE license_id = %s",
                            (binary(photo), entity.id))
        return entity.id

    def renew(self, license_id, officer_id, method):
        row = self.db.execute("CALL sp_renew_license(%s, %s, %s, NULL)", (license_id, officer_id, method))
        return row["p_new_expiry"]


class PermitRepository(BaseRepository):
    TABLE, PK, MODEL = "vehicle_permits", "permit_id", VehiclePermit
    LIST_SQL = "SELECT * FROM v_permit_details"
    SEARCH = ("permit_number", "plate_number", "permit_type", "status")
    UPDATE_COLS = ("status",)
    CAN_DELETE = False

    def insert(self, entity):
        row = self.db.execute("CALL sp_issue_vehicle_permit(%s, %s, %s, %s, NULL)",
                              (entity.vehicle_id, entity.permit_type_id, entity.issued_by, entity.payment_method))
        entity.id = row["p_permit_id"]
        return entity.id


class FineRepository(BaseRepository):
    TABLE, PK, MODEL = "fines", "fine_id", Fine
    LIST_SQL = "SELECT * FROM v_fine_details"
    SEARCH = ("ticket_number", "driver_name", "plate_number", "violation", "status", "location")
    # amount, demerit points, due date and ticket number are filled in by a trigger
    INSERT_COLS = ("driver_id", "vehicle_id", "violation_id", "officer_id", "location")
    UPDATE_COLS = ("location", "status")

    def pay(self, fine_id, method, officer_id):
        row = self.db.execute("CALL sp_pay_fine(%s, %s, %s, NULL)", (fine_id, method, officer_id))
        return row["p_receipt"]


class PaymentRepository(BaseRepository):
    TABLE, PK, MODEL = "payments", "payment_id", Payment
    LIST_SQL = "SELECT * FROM v_payment_details"
    SEARCH = ("receipt_number", "driver_name", "payment_type", "reference", "method")
    CAN_DELETE = False

    def insert(self, entity):
        raise DatabaseError("Payments are created automatically when a license, permit or fine is paid.")

    def update(self, entity):
        raise DatabaseError("Payments cannot be changed.")


class TestRepository(BaseRepository):
    __test__ = False                       # stop pytest treating this class as a test
    TABLE, PK, MODEL = "driving_tests", "test_id", DrivingTest
    LIST_SQL = "SELECT * FROM v_test_details"
    SEARCH = ("driver_name", "category_code", "test_type")
    UPDATE_COLS = ("category_id", "test_type", "test_date", "score")


class InspectionRepository(BaseRepository):
    TABLE, PK, MODEL = "inspections", "inspection_id", Inspection
    LIST_SQL = "SELECT * FROM v_inspection_details"
    SEARCH = ("plate_number", "result", "inspector_name", "remarks")
    UPDATE_COLS = ("inspection_date", "result", "odometer_km", "remarks")


_HASH = "encode(sha256(convert_to(%s || ':' || %s, 'UTF8')), 'hex')"      # same rule as fn_authenticate


class OfficerRepository(BaseRepository):
    TABLE, PK, MODEL = "officers", "officer_id", Officer
    LIST_SQL = ("SELECT o.officer_id, o.badge_number, o.full_name, o.role, o.district_id, o.phone, o.email, "
                "o.username, o.is_active, o.hired_date, d.name AS district_name "
                "FROM officers o JOIN districts d ON d.district_id = o.district_id")
    SEARCH = ("badge_number", "full_name", "role", "username", "district_name")
    CAN_DELETE = False

    def insert(self, entity):
        data = entity.to_db()
        cols = list(data.keys())
        sql = (f"INSERT INTO officers ({', '.join(cols)}, password_hash) "
               f"VALUES ({', '.join(['%s'] * len(cols))}, {_HASH}) RETURNING officer_id")
        row = self.db.execute(sql, [data[c] for c in cols] + [entity.username, entity.password_for_save()])
        entity.id = row["officer_id"]
        return entity.id

    def update(self, entity):
        data = entity.to_db()
        cols = list(data.keys())
        old = self.db.fetch_one("SELECT username FROM officers WHERE officer_id = %s", (entity.id,))
        if old and old["username"] != entity.username and not entity.password_for_save():
            raise DatabaseError("When the username changes you must also enter a new password.")
        sets = [c + " = %s" for c in cols]
        params = [data[c] for c in cols]
        if entity.password_for_save():
            sets.append(f"password_hash = {_HASH}")
            params += [entity.username, entity.password_for_save()]
        self.db.execute(f"UPDATE officers SET {', '.join(sets)} WHERE officer_id = %s", params + [entity.id])

    def authenticate(self, username, password):
        """Return an Officer when the credentials are right, otherwise None."""
        row = self.db.fetch_one("SELECT * FROM fn_authenticate(%s, %s)", (username, password))
        if not row:
            return None
        return Officer(entity_id=row["officer_id"], badge_number=row["badge_number"],
                       full_name=row["full_name"], role=row["role"], district_id=1,
                       username=username)


class LookupRepository:
    """Small (id, label) lists for the combo boxes."""

    def __init__(self, db):
        self.db = db

    def _pairs(self, sql, params=None):
        return [(r["id"], r["label"]) for r in self.db.fetch_all(sql, params)]

    def districts(self):
        return self._pairs("SELECT district_id AS id, name || ' (' || region || ')' AS label FROM districts ORDER BY name")

    def categories(self):
        return self._pairs("SELECT category_id AS id, code || ' - ' || description AS label FROM license_categories ORDER BY code")

    def vehicle_types(self):
        return self._pairs("SELECT type_id AS id, name AS label FROM vehicle_types ORDER BY name")

    def permit_types(self):
        return self._pairs("SELECT permit_type_id AS id, name AS label FROM permit_types ORDER BY permit_type_id")

    def violations(self):
        return self._pairs("SELECT violation_id AS id, code || ' - ' || description || ' (Le ' || fine_amount || ')' AS label "
                           "FROM violation_types ORDER BY code")

    def drivers(self):
        return self._pairs("SELECT driver_id AS id, first_name || ' ' || last_name || ' (' || national_id || ')' AS label "
                           "FROM drivers WHERE is_active ORDER BY last_name, first_name")

    def vehicles(self):
        return self._pairs("SELECT vehicle_id AS id, plate_number || ' - ' || make || ' ' || model AS label "
                           "FROM vehicles ORDER BY plate_number")

    def roles(self):
        return [(r, r) for r in ("Admin", "Licensing Clerk", "Examiner", "Inspector", "Traffic Officer")]


class ReportRepository:
    """Runs the read-only reports shown on the Reports tab and the dashboard."""

    REPORTS = {
        "Licenses expiring in 30 days": "SELECT * FROM v_licenses_expiring_soon",
        "Unpaid and overdue fines": "SELECT * FROM v_unpaid_fines ORDER BY days_overdue DESC",
        "Driver demerit points": "SELECT driver_name, fines_last_24_months, demerit_points, standing "
                                 "FROM v_driver_demerit_summary ORDER BY demerit_points DESC",
        "Monthly revenue": "SELECT * FROM v_monthly_revenue",
        "Officer activity": "SELECT full_name, role, licenses_issued, tests_conducted, inspections_done, "
                            "fines_issued, payments_received FROM v_officer_activity ORDER BY full_name",
        "Vehicles and last inspection": "SELECT plate_number, make, model, owner_name, status, "
                                        "last_inspection_date, last_inspection_result FROM v_vehicle_details "
                                        "ORDER BY plate_number",
        "Records without a photo": "SELECT 'Driver' AS record, national_id AS reference, "
                                   "first_name || ' ' || last_name AS name FROM drivers WHERE photo IS NULL "
                                   "UNION ALL SELECT 'Vehicle', plate_number, make || ' ' || model "
                                   "FROM vehicles WHERE photo IS NULL "
                                   "UNION ALL SELECT 'License', license_number, '' "
                                   "FROM driving_licenses WHERE photo IS NULL ORDER BY 1, 2",
        "Audit trail (latest 100)": "SELECT log_id, table_name, operation, record_id, changed_at "
                                    "FROM audit_log ORDER BY log_id DESC LIMIT 100",
    }

    def __init__(self, db):
        self.db = db

    def run(self, name):
        rows = self.db.fetch_all(self.REPORTS[name])
        return (list(rows[0].keys()) if rows else []), rows

    def revenue_between(self, start, end):
        rows = self.db.fetch_all("SELECT * FROM fn_revenue_report(%s, %s)", (start, end))
        return (list(rows[0].keys()) if rows else ["payment_type", "payments_count", "total_amount"]), rows

    def dashboard(self):
        return self.db.fetch_one("SELECT * FROM v_dashboard_summary")

    def housekeeping(self):
        row = self.db.execute("CALL sp_refresh_statuses(0, 0, 0)")
        return row["p_licenses_expired"], row["p_permits_expired"], row["p_fines_overdue"]
