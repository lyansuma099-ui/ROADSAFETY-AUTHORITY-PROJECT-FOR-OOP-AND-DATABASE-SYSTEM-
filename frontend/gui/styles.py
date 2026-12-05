"""Application style sheet (Qt Style Sheet = CSS for widgets)."""

PRIMARY = "#0b6e4f"
PRIMARY_DARK = "#08523b"
ACCENT = "#f2b705"
BACKGROUND = "#f4f6f8"

STYLESHEET = f"""
QWidget {{ font-family: 'Segoe UI', 'Noto Sans', Arial; font-size: 10pt; }}
QMainWindow, QDialog, QTabWidget::pane {{ background: {BACKGROUND}; }}
QLabel#Header {{ background: {PRIMARY}; color: white; padding: 10px 16px; font-size: 13pt; font-weight: bold; }}
QLabel#SubHeader {{ background: {PRIMARY_DARK}; color: #e8f3ee; padding: 4px 16px; }}
QTabBar::tab {{ padding: 8px 16px; background: #dfe5e9; border: 1px solid #c8d0d6; border-bottom: none; }}
QTabBar::tab:selected {{ background: white; font-weight: bold; color: {PRIMARY}; }}
QGroupBox {{ background: white; border: 1px solid #c8d0d6; border-radius: 6px; margin-top: 14px; padding: 12px 8px 8px 8px; }}
QGroupBox::title {{ subcontrol-origin: margin; left: 10px; padding: 0 6px; color: {PRIMARY}; font-weight: bold; }}
QPushButton {{ background: {PRIMARY}; color: white; border: none; border-radius: 4px; padding: 6px 14px; }}
QPushButton:hover {{ background: {PRIMARY_DARK}; }}
QPushButton:disabled {{ background: #a9b4ba; }}
QPushButton#Danger {{ background: #b3261e; }}
QPushButton#Danger:hover {{ background: #8c1d18; }}
QPushButton#Secondary {{ background: #5f6b73; }}
QLineEdit, QComboBox, QDateEdit, QSpinBox {{ border: 1px solid #b8c1c8; border-radius: 4px; padding: 4px; background: white; }}
QLineEdit:focus, QComboBox:focus, QDateEdit:focus, QSpinBox:focus {{ border: 1px solid {PRIMARY}; }}
QTableWidget {{ background: white; alternate-background-color: #eef3f1; gridline-color: #dde3e7; selection-background-color: {PRIMARY}; selection-color: white; }}
QHeaderView::section {{ background: #dfe9e5; padding: 5px; border: none; border-right: 1px solid #c8d0d6; font-weight: bold; }}
QFrame#Card {{ background: white; border: 1px solid #c8d0d6; border-left: 5px solid {PRIMARY}; border-radius: 6px; }}
QLabel#CardValue {{ font-size: 20pt; font-weight: bold; color: {PRIMARY}; }}
QLabel#CardTitle {{ color: #5f6b73; }}
"""
