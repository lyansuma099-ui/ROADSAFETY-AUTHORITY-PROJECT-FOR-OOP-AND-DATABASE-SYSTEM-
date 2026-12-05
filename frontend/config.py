"""Application settings.

Database connection values are read from environment variables so that NO
password is stored in the source code (Digital Public Goods: security by design).
Override them like this (Linux/macOS):   export RSA_DB_PASSWORD=mysecret
(Windows PowerShell):                    $env:RSA_DB_PASSWORD="mysecret"
"""
import os

APP_NAME = "Road Safety Authority - Digital Permit & License Management System"
APP_VERSION = "1.0.0"

DB_SETTINGS = {
    "host": os.environ.get("RSA_DB_HOST", "localhost"),
    "port": int(os.environ.get("RSA_DB_PORT", "5432")),
    "dbname": os.environ.get("RSA_DB_NAME", "road_safety_db"),
    "user": os.environ.get("RSA_DB_USER", "postgres"),
    "password": os.environ.get("RSA_DB_PASSWORD", ""),
}
