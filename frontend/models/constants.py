"""Immutable reference values.

TUPLES are used on purpose: these values never change while the program runs
(OOP 1 Task 3 - "use tuples for immutable values").
"""
from collections import namedtuple

GENDERS = ("M", "F")
OFFICER_ROLES = ("Admin", "Licensing Clerk", "Examiner", "Inspector", "Traffic Officer")
LICENSE_STATUSES = ("Active", "Expired", "Suspended", "Revoked")
PERMIT_STATUSES = ("Active", "Expired", "Revoked")
VEHICLE_STATUSES = ("Active", "Scrapped", "Stolen")
FINE_STATUSES = ("Unpaid", "Paid", "Overdue", "Cancelled")
PAYMENT_METHODS = ("Cash", "Mobile Money", "Bank Transfer", "Card")
TEST_TYPES = ("Theory", "Practical")
INSPECTION_RESULTS = ("Pass", "Fail", "Conditional")

PASS_MARK = 50                 # a driving test is passed with a score >= 50
DEMERIT_LIMIT = 12             # license suspended at 12 demerit points
EXPIRY_WARNING_DAYS = 30       # "renew now" window

# A named tuple is an immutable record
Money = namedtuple("Money", ["amount", "currency"])
CURRENCY = "Le"
