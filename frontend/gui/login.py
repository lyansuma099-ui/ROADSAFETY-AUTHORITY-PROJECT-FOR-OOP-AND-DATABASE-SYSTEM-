"""Login dialog."""
from PyQt6.QtCore import Qt
from PyQt6.QtWidgets import (QDialog, QFormLayout, QLabel, QLineEdit, QPushButton, QVBoxLayout)

from config import APP_NAME
from database.connection import Database
from database.repositories import OfficerRepository
from models.errors import DatabaseError
from services.session import Session


class LoginDialog(QDialog):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Sign in")
        self.setMinimumWidth(420)
        layout = QVBoxLayout(self)

        title = QLabel("Road Safety Authority")
        title.setObjectName("Header")
        sub = QLabel("Digital Permit & License Management System")
        sub.setObjectName("SubHeader")
        layout.addWidget(title)
        layout.addWidget(sub)

        form = QFormLayout()
        self.username = QLineEdit()
        self.username.setPlaceholderText("e.g. admin")
        self.password = QLineEdit()
        self.password.setEchoMode(QLineEdit.EchoMode.Password)
        self.password.returnPressed.connect(self.sign_in)
        form.addRow("Username", self.username)
        form.addRow("Password", self.password)
        layout.addLayout(form)

        self.message = QLabel("")
        self.message.setWordWrap(True)
        self.message.setStyleSheet("color: #b3261e;")
        layout.addWidget(self.message)

        button = QPushButton("Sign in")
        button.setDefault(True)
        button.clicked.connect(self.sign_in)
        layout.addWidget(button)

        hint = QLabel("Demo account: admin / admin@2026")
        hint.setAlignment(Qt.AlignmentFlag.AlignCenter)
        hint.setStyleSheet("color: #5f6b73;")
        layout.addWidget(hint)

    def sign_in(self):
        username, password = self.username.text().strip(), self.password.text()
        if not username or not password:
            self.message.setText("Enter your username and password.")
            return
        try:
            officer = OfficerRepository(Database.instance()).authenticate(username, password)
        except DatabaseError as exc:
            self.message.setText(str(exc))
            return
        if officer is None:
            self.message.setText("Wrong username or password, or the account is disabled.")
            self.password.clear()
            return
        Session.login(officer)
        self.accept()
