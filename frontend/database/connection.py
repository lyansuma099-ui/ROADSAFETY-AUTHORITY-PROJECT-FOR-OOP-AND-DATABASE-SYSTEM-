"""PostgreSQL connection wrapper (OOP 1 Task 7: psycopg2).

Every SQL statement in the program is PARAMETERISED (%s placeholders), so user
input can never be executed as SQL (protection against SQL injection).
"""
from contextlib import contextmanager

from models.errors import DatabaseError

try:
    import psycopg2
    import psycopg2.extras
except ImportError:                                   # pragma: no cover
    psycopg2 = None


def binary(data):
    """Wrap bytes so psycopg2 sends them to a BYTEA column."""
    if psycopg2 is None:                              # pragma: no cover
        raise DatabaseError("The 'psycopg2' package is not installed. Run:  pip install -r requirements.txt")
    return psycopg2.Binary(data)


class Database:
    """One shared connection for the whole application (Singleton)."""

    _instance = None

    def __init__(self, settings):
        self._settings = dict(settings)
        self._conn = None

    # ---- singleton access -----------------------------------------------------
    @classmethod
    def configure(cls, settings):
        cls._instance = cls(settings)
        return cls._instance

    @classmethod
    def instance(cls):
        if cls._instance is None:
            raise DatabaseError("The database has not been configured.")
        return cls._instance

    # ---- connection -------------------------------------------------------------
    def connect(self):
        if psycopg2 is None:
            raise DatabaseError("The 'psycopg2' package is not installed. Run:  pip install -r requirements.txt")
        if self._conn is not None and not self._conn.closed:
            return self._conn
        try:
            self._conn = psycopg2.connect(connect_timeout=5, **self._settings)
        except psycopg2.Error as exc:
            raise DatabaseError(
                "Cannot connect to PostgreSQL.\n"
                f"Server: {self._settings['host']}:{self._settings['port']}  Database: {self._settings['dbname']}\n"
                "Check that PostgreSQL is running, the database exists (backend/run_all.sh) and the "
                f"RSA_DB_* settings are correct.\n\nDetails: {self._clean(exc)}") from exc
        return self._conn

    def close(self):
        if self._conn is not None and not self._conn.closed:
            self._conn.close()
        self._conn = None

    # ---- helpers ------------------------------------------------------------------
    @staticmethod
    def _clean(exc):
        """Turn a psycopg2 error into a short readable sentence (trigger messages show up here)."""
        diag = getattr(exc, "diag", None)
        primary = (getattr(diag, "message_primary", None) or str(exc)).strip()
        detail = (getattr(diag, "message_detail", None) or "").strip()
        return f"{primary} ({detail})" if detail else primary

    @contextmanager
    def cursor(self):
        """Yield a dict cursor; COMMIT on success, ROLLBACK on any error."""
        conn = self.connect()
        cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
        try:
            yield cur
            conn.commit()
        except psycopg2.Error as exc:
            conn.rollback()
            raise DatabaseError(self._clean(exc)) from exc
        except Exception:
            conn.rollback()
            raise
        finally:
            cur.close()

    def fetch_all(self, sql, params=None):
        with self.cursor() as cur:
            cur.execute(sql, params or ())
            return [dict(row) for row in cur.fetchall()]

    def fetch_one(self, sql, params=None):
        rows = self.fetch_all(sql, params)
        return rows[0] if rows else None

    def execute(self, sql, params=None):
        """Run INSERT / UPDATE / DELETE / CALL. Returns the first row if the statement returns one."""
        with self.cursor() as cur:
            cur.execute(sql, params or ())
            return dict(cur.fetchone()) if cur.description else None

    def pop_notices(self):
        """Messages raised with RAISE NOTICE (e.g. 'license suspended automatically')."""
        conn = self._conn
        if conn is None:
            return []
        messages = [n.replace("NOTICE:", "").strip() for n in conn.notices]
        del conn.notices[:]
        return messages
