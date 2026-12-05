"""Start the Road Safety Authority application:   python main.py"""
import sys

from PyQt6.QtWidgets import QApplication, QDialog, QMessageBox

from config import DB_SETTINGS
from database.connection import Database
from gui.login import LoginDialog
from gui.main_window import MainWindow
from gui.styles import STYLESHEET
from models.errors import DatabaseError


def main():
    app = QApplication(sys.argv)
    app.setStyleSheet(STYLESHEET)
    db = Database.configure(DB_SETTINGS)

    try:
        db.connect()
    except DatabaseError as exc:
        QMessageBox.critical(None, "Database connection", str(exc))
        return 1

    while True:                                    # the loop lets an officer log out and sign in again
        if LoginDialog().exec() != QDialog.DialogCode.Accepted:
            break
        window = MainWindow()
        window.show()
        app.exec()
        if not window.logout_requested:
            break
        db.connect()
    db.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
