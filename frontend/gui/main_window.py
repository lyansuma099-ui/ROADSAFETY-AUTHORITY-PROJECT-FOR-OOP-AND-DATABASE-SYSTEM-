"""Main window: one tab per section the logged-in officer is allowed to open."""
from PyQt6.QtGui import QAction
from PyQt6.QtWidgets import QLabel, QMainWindow, QMessageBox, QTabWidget, QVBoxLayout, QWidget

from config import APP_NAME, APP_VERSION
from database.connection import Database
from models import BaseEntity
from services.session import Session

from .dashboard import DashboardTab, ReportsTab
from .tabs import (DriversTab, ExamTestsTab, FinesTab, InspectionsTab, LicensesTab, OfficersTab, PaymentsTab,
                   PermitsTab, VehiclesTab)

# (tab title, section key used for permissions, tab class)
SECTIONS = (
    ("Drivers", "drivers", DriversTab),
    ("Vehicles", "vehicles", VehiclesTab),
    ("Driving tests", "tests", ExamTestsTab),
    ("Licenses", "licenses", LicensesTab),
    ("Inspections", "inspections", InspectionsTab),
    ("Vehicle permits", "permits", PermitsTab),
    ("Fines", "fines", FinesTab),
    ("Payments", "payments", PaymentsTab),
    ("Officers", "officers", OfficersTab),
)


class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.logout_requested = False
        officer = Session.officer()
        self.setWindowTitle(f"{APP_NAME}  -  {officer.full_name} ({officer.role})")
        self.resize(1250, 780)
        db = Database.instance()

        central = QWidget()
        layout = QVBoxLayout(central)
        layout.setContentsMargins(0, 0, 0, 0)
        header = QLabel("Road Safety Authority  |  Digital Permit & License Management")
        header.setObjectName("Header")
        sub = QLabel(f"Signed in as {officer.full_name}  -  {officer.role}  -  badge {officer.badge_number}")
        sub.setObjectName("SubHeader")
        layout.addWidget(header)
        layout.addWidget(sub)

        self.tabs = QTabWidget()
        layout.addWidget(self.tabs, 1)
        self.setCentralWidget(central)

        self.dashboard = DashboardTab(db)
        self.tabs.addTab(self.dashboard, "Dashboard")
        self.crud_tabs = []
        for title, section, tab_class in SECTIONS:
            if Session.access(section) is None:
                continue                                   # this role may not open the section
            tab = tab_class(db)
            tab.data_changed.connect(self.refresh_all)
            self.crud_tabs.append(tab)
            suffix = "  (view)" if tab.read_only else ""
            self.tabs.addTab(tab, title + suffix)
        self.tabs.addTab(ReportsTab(db), "Reports")
        self.tabs.currentChanged.connect(self._tab_changed)

        self._build_menu()
        self.statusBar().showMessage(f"Connected to database '{db._settings['dbname']}' on {db._settings['host']}")

    def _build_menu(self):
        file_menu = self.menuBar().addMenu("&File")
        logout = QAction("Log out", self)
        logout.triggered.connect(self.logout)
        quit_action = QAction("Exit", self)
        quit_action.triggered.connect(self.close)
        file_menu.addAction(logout)
        file_menu.addAction(quit_action)
        help_menu = self.menuBar().addMenu("&Help")
        about = QAction("About", self)
        about.triggered.connect(self.about)
        help_menu.addAction(about)

    def _tab_changed(self, index):
        widget = self.tabs.widget(index)
        if widget is self.dashboard:
            self.dashboard.refresh()
        elif widget in self.crud_tabs:
            widget.reload_lookups()                      # new drivers / vehicles appear in the combo boxes
            widget.refresh()

    def refresh_all(self):
        self.dashboard.refresh()

    def logout(self):
        self.logout_requested = True
        self.close()

    def about(self):
        counts = ", ".join(f"{name}: {BaseEntity._instances_created[name]}"
                           for name in sorted(BaseEntity._instances_created))
        QMessageBox.about(self, "About",
                          f"<b>{APP_NAME}</b><br>Version {APP_VERSION}<br><br>"
                          "OOP 1 + Database Systems group project.<br>"
                          "Front end: Python / PyQt6 &nbsp; Back end: PostgreSQL.<br><br>"
                          f"Objects created this session - {counts}")

    def closeEvent(self, event):
        if not self.logout_requested:
            Database.instance().close()
        Session.logout()
        super().closeEvent(event)
