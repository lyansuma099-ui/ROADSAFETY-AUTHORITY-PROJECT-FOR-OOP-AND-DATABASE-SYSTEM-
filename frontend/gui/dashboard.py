"""Dashboard (headline numbers) and Reports tab."""
import csv
from datetime import date, timedelta

from PyQt6.QtCore import QDate, Qt
from PyQt6.QtWidgets import (QAbstractItemView, QComboBox, QDateEdit, QFileDialog, QFrame, QGridLayout, QHBoxLayout,
                             QHeaderView, QLabel, QMessageBox, QPushButton, QTableWidget, QTableWidgetItem,
                             QVBoxLayout, QWidget)

from database.connection import Database
from database.repositories import ReportRepository
from models.errors import DatabaseError
from services.session import Session

from .widgets import format_value


def fill_table(table, headers, rows):
    table.setSortingEnabled(False)
    table.clear()
    table.setColumnCount(len(headers))
    table.setHorizontalHeaderLabels([h.replace("_", " ").title() for h in headers])
    table.setRowCount(len(rows))
    for r, row in enumerate(rows):
        for c, header in enumerate(headers):
            table.setItem(r, c, QTableWidgetItem(format_value(row[header])))
    table.setSortingEnabled(True)


def make_table():
    table = QTableWidget()
    table.setEditTriggers(QAbstractItemView.EditTrigger.NoEditTriggers)
    table.setAlternatingRowColors(True)
    table.horizontalHeader().setSectionResizeMode(QHeaderView.ResizeMode.Stretch)
    table.verticalHeader().setVisible(False)
    return table


class DashboardTab(QWidget):
    CARDS = (("Active drivers", "active_drivers"), ("Active vehicles", "active_vehicles"),
             ("Valid licenses", "valid_licenses"), ("Suspended licenses", "suspended_licenses"),
             ("Licenses expiring (30 days)", "licenses_expiring_30d"), ("Valid vehicle permits", "valid_permits"),
             ("Unpaid fines", "unpaid_fines"), ("Unpaid fines (Le)", "unpaid_fines_amount"),
             ("Revenue this month (Le)", "revenue_this_month"))

    def __init__(self, db):
        super().__init__()
        self.reports = ReportRepository(db)
        self._values = {}
        root = QVBoxLayout(self)
        grid = QGridLayout()
        for i, (title, key) in enumerate(self.CARDS):
            card = QFrame()
            card.setObjectName("Card")
            layout = QVBoxLayout(card)
            value = QLabel("-")
            value.setObjectName("CardValue")
            caption = QLabel(title)
            caption.setObjectName("CardTitle")
            layout.addWidget(value)
            layout.addWidget(caption)
            grid.addWidget(card, i // 3, i % 3)
            self._values[key] = value
        root.addLayout(grid)

        row = QHBoxLayout()
        row.addWidget(QLabel("Licenses that expire within 30 days:"))
        row.addStretch(1)
        refresh = QPushButton("Refresh")
        refresh.clicked.connect(self.refresh)
        row.addWidget(refresh)
        if Session.access("dashboard-housekeeping") == "rw":
            clean = QPushButton("Run daily housekeeping")
            clean.setObjectName("Secondary")
            clean.setToolTip("Marks expired licenses/permits and overdue fines")
            clean.clicked.connect(self.housekeeping)
            row.addWidget(clean)
        root.addLayout(row)
        self.table = make_table()
        root.addWidget(self.table, 1)
        self.refresh()

    def refresh(self):
        try:
            summary = self.reports.dashboard()
            headers, rows = self.reports.run("Licenses expiring in 30 days")
        except DatabaseError as exc:
            QMessageBox.critical(self, "Database", str(exc))
            return
        for key, label in self._values.items():
            label.setText(format_value(summary[key]))
        fill_table(self.table, headers or ["license_number"], rows)

    def housekeeping(self):
        try:
            licenses, permits, fines = self.reports.housekeeping()
        except DatabaseError as exc:
            QMessageBox.critical(self, "Housekeeping", str(exc))
            return
        QMessageBox.information(self, "Housekeeping done",
                                f"Licenses expired: {licenses}\nPermits expired: {permits}\nFines marked overdue: {fines}")
        self.refresh()


class ReportsTab(QWidget):
    REVENUE = "Revenue between two dates"

    def __init__(self, db):
        super().__init__()
        self.reports = ReportRepository(db)
        self.headers, self.rows = [], []
        root = QVBoxLayout(self)
        bar = QHBoxLayout()
        self.combo = QComboBox()
        names = list(self.reports.REPORTS)
        if Session.access("audit") is None:
            names.remove("Audit trail (latest 100)")
        self.combo.addItems(names + [self.REVENUE])
        self.start = QDateEdit()
        self.end = QDateEdit()
        for edit, d in ((self.start, date.today() - timedelta(days=365)), (self.end, date.today())):
            edit.setCalendarPopup(True)
            edit.setDisplayFormat("yyyy-MM-dd")
            edit.setDate(QDate(d.year, d.month, d.day))
        run = QPushButton("Run report")
        run.clicked.connect(self.run_report)
        export = QPushButton("Export to CSV")
        export.setObjectName("Secondary")
        export.clicked.connect(self.export_csv)
        for widget in (QLabel("Report:"), self.combo, QLabel("From"), self.start, QLabel("To"), self.end, run, export):
            bar.addWidget(widget)
        root.addLayout(bar)
        self.table = make_table()
        root.addWidget(self.table, 1)
        self.status = QLabel("")
        root.addWidget(self.status)

    def run_report(self):
        name = self.combo.currentText()
        try:
            if name == self.REVENUE:
                self.headers, self.rows = self.reports.revenue_between(self.start.date().toPyDate(),
                                                                       self.end.date().toPyDate())
            else:
                self.headers, self.rows = self.reports.run(name)
        except DatabaseError as exc:
            QMessageBox.critical(self, "Report", str(exc))
            return
        fill_table(self.table, self.headers or ["result"], self.rows)
        self.status.setText(f"{len(self.rows)} row(s)")

    def export_csv(self):
        if not self.rows:
            QMessageBox.information(self, "Export", "Run a report that returns rows first.")
            return
        path, _ = QFileDialog.getSaveFileName(self, "Save report", "report.csv", "CSV files (*.csv)")
        if not path:
            return
        with open(path, "w", newline="", encoding="utf-8") as handle:
            writer = csv.writer(handle)
            writer.writerow(self.headers)
            for row in self.rows:
                writer.writerow([format_value(row[h]) for h in self.headers])
        QMessageBox.information(self, "Export", f"Saved {len(self.rows)} rows to:\n{path}")
