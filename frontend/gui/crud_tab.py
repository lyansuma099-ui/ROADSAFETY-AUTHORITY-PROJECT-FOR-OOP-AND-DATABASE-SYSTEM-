"""CrudTab: a complete Create / Read / Update / Delete screen.

One class serves every table of the system.  A concrete tab only supplies
a repository, the form fields and the table columns - this is INHERITANCE and
POLYMORPHISM again: the GUI calls repo.insert(obj) and each repository does
the right thing (plain INSERT, or a stored procedure).
"""
from PyQt6.QtCore import Qt, pyqtSignal
from PyQt6.QtWidgets import (QAbstractItemView, QHBoxLayout, QHeaderView, QInputDialog, QLabel, QLineEdit,
                             QMessageBox, QPushButton, QScrollArea, QSplitter, QTableWidget,
                             QTableWidgetItem, QVBoxLayout, QWidget)

from database.connection import Database
from models import PAYMENT_METHODS
from models.errors import DatabaseError, RSAError, ValidationError
from services.registry import Registry
from services.session import Session

from .widgets import FormPanel, format_value


def choose_payment_method(parent):
    """Ask the clerk how the customer paid.  Returns None when cancelled."""
    method, ok = QInputDialog.getItem(parent, "Payment", "Payment method:", list(PAYMENT_METHODS), 0, False)
    return method if ok else None


class CrudTab(QWidget):
    data_changed = pyqtSignal()                 # tells other tabs to refresh their combo boxes

    def __init__(self, title, section, repo, fields, columns, officer_field=None, allow_add=True):
        super().__init__()
        self.title, self.section, self.repo = title, section, repo
        self.columns = columns                  # [(header, key), ...]
        self.officer_field = officer_field      # e.g. 'issued_by' -> filled with the logged-in officer
        self.registry = Registry(title)         # in-memory dict of the loaded objects
        self.selected_id = None
        self.photo_required = True              # a NEW record with a photo field must come with a photo
        self.read_only = Session.access(section) != "rw"
        self._build_ui(fields, allow_add)
        self.refresh()

    # ====================================================================== UI
    def _build_ui(self, fields, allow_add):
        root = QVBoxLayout(self)

        top = QHBoxLayout()
        self.search_box = QLineEdit()
        self.search_box.setPlaceholderText(f"Search {self.title.lower()} ...")
        self.search_box.returnPressed.connect(self.refresh)
        btn_search = QPushButton("Search")
        btn_search.clicked.connect(self.refresh)
        btn_reset = QPushButton("Show all")
        btn_reset.setObjectName("Secondary")
        btn_reset.clicked.connect(self._reset_search)
        top.addWidget(self.search_box, 1)
        top.addWidget(btn_search)
        top.addWidget(btn_reset)
        root.addLayout(top)

        self.table = QTableWidget(0, len(self.columns))
        self.table.setHorizontalHeaderLabels([h for h, _ in self.columns])
        self.table.setEditTriggers(QAbstractItemView.EditTrigger.NoEditTriggers)
        self.table.setSelectionBehavior(QAbstractItemView.SelectionBehavior.SelectRows)
        self.table.setSelectionMode(QAbstractItemView.SelectionMode.SingleSelection)
        self.table.setAlternatingRowColors(True)
        self.table.setSortingEnabled(True)
        self.table.horizontalHeader().setSectionResizeMode(QHeaderView.ResizeMode.Stretch)
        self.table.verticalHeader().setVisible(False)
        self.table.itemSelectionChanged.connect(self._on_select)

        self.count_label = QLabel("")
        left = QWidget()
        left_layout = QVBoxLayout(left)
        left_layout.setContentsMargins(0, 0, 0, 0)
        left_layout.addWidget(self.table)
        left_layout.addWidget(self.count_label)

        splitter = QSplitter(Qt.Orientation.Horizontal)
        splitter.addWidget(left)

        self.form = None
        if fields:
            self.form = FormPanel(f"{self.title} details", fields)
            right = QWidget()
            right_layout = QVBoxLayout(right)
            scroll = QScrollArea()
            scroll.setWidgetResizable(True)
            scroll.setWidget(self.form)
            right_layout.addWidget(scroll)
            right_layout.addLayout(self._build_buttons(allow_add))
            splitter.addWidget(right)
            splitter.setStretchFactor(0, 3)
            splitter.setStretchFactor(1, 2)
        root.addWidget(splitter, 1)

    def _build_buttons(self, allow_add):
        row = QHBoxLayout()
        self.btn_add = QPushButton("Add new")
        self.btn_update = QPushButton("Update")
        self.btn_delete = QPushButton("Delete")
        self.btn_delete.setObjectName("Danger")
        self.btn_clear = QPushButton("Clear form")
        self.btn_clear.setObjectName("Secondary")
        self.btn_add.clicked.connect(self.add_record)
        self.btn_update.clicked.connect(self.update_record)
        self.btn_delete.clicked.connect(self.delete_record)
        self.btn_clear.clicked.connect(self.clear_form)
        for button in (self.btn_add, self.btn_update, self.btn_delete, self.btn_clear):
            row.addWidget(button)
        self.extra_buttons = []
        for text, callback in self.extra_actions():
            button = QPushButton(text)
            button.clicked.connect(callback)
            row.addWidget(button)
            self.extra_buttons.append(button)
        if self.read_only:
            for b in (self.btn_add, self.btn_update, self.btn_delete, *self.extra_buttons):
                b.setEnabled(False)
            self.form.set_read_only(True)
        else:
            self.btn_add.setEnabled(allow_add)
            self.btn_delete.setVisible(self.repo.CAN_DELETE)
        return row

    def extra_actions(self):
        """Override in a subclass to add buttons: return [(text, callback), ...]."""
        return []

    # ====================================================================== data -> table
    def _reset_search(self):
        self.search_box.clear()
        self.refresh()

    def refresh(self):
        try:
            self.registry.load(self.repo.list_all(self.search_box.text()))
        except DatabaseError as exc:
            self._error(str(exc))
            return
        keys = [k for _, k in self.columns]
        rows = self.registry.display(keys)
        ids = [e.id for e in self.registry]
        self.table.setSortingEnabled(False)
        self.table.setRowCount(len(rows))
        for r, (row, entity_id) in enumerate(zip(rows, ids)):
            for c, value in enumerate(row):
                item = QTableWidgetItem(format_value(value))
                item.setData(Qt.ItemDataRole.UserRole, entity_id)
                self.table.setItem(r, c, item)
        self.table.setSortingEnabled(True)
        self.count_label.setText(f"{len(rows)} record(s)")
        self.selected_id = None

    def reload_lookups(self):
        if self.form:
            try:
                self.form.reload_choices()
            except DatabaseError as exc:
                self._error(str(exc))

    # ====================================================================== table -> form
    def _on_select(self):
        items = self.table.selectedItems()
        if not items or not self.form:
            return
        self.selected_id = items[0].data(Qt.ItemDataRole.UserRole)
        entity = self.registry.get(self.selected_id)
        if entity:
            self.form.set_data(entity.to_dict())
            self.form.set_editing_existing(True)
            self.load_photo(self.selected_id)
            self.on_selected(entity)

    def on_selected(self, entity):
        """Hook for subclasses."""

    def clear_form(self):
        if self.form:
            self.form.clear()
        self.table.clearSelection()
        self.selected_id = None

    # ====================================================================== CRUD
    def build_entity(self, entity_id=None):
        data = self.form.get_data()
        if entity_id is not None:
            data[self.repo.PK] = entity_id
        elif self.officer_field:
            data[self.officer_field] = Session.officer_id()
        data.pop(self.form.photo_key(), None)           # the photo is not part of the model; saved by the repository
        entity = self.repo.MODEL.from_row(data)        # setters validate every field
        entity.validate()
        return entity

    def before_save(self, entity, is_new):
        """Hook: raise ValidationError to stop saving."""

    # ---------------------------------------------------------------- photo
    def current_photo(self):
        """JPEG bytes in the form's photo picker, or None."""
        picker = self.form.photo_picker() if self.form else None
        return picker.photo_bytes() if picker else None

    def check_photo(self):
        """A new record must have a photo (face of the driver, picture of the vehicle, holder of the license)."""
        if self.form and self.form.photo_key() and self.photo_required and not self.current_photo():
            raise ValidationError(f"A photo is required. Press 'Take photo' (camera) or 'Choose file' "
                                  f"in the form before saving this {self.title.lower().rstrip('s')}.")

    def load_photo(self, entity_id):
        """Show the stored photo of the selected record."""
        picker = self.form.photo_picker() if self.form else None
        if picker is None:
            return
        try:
            picker.set_photo(self.repo.get_photo(entity_id))
        except DatabaseError as exc:
            self._error(str(exc))

    def _run(self, action, success_message):
        try:
            action()
        except ValidationError as exc:
            QMessageBox.warning(self, "Please check the form", str(exc))
            return False
        except (DatabaseError, RSAError) as exc:
            self._error(str(exc))
            return False
        notices = Database.instance().pop_notices()
        QMessageBox.information(self, "Done", success_message + ("\n\n" + "\n".join(notices) if notices else ""))
        self.refresh()
        self.data_changed.emit()
        return True

    def add_record(self):
        def action():
            entity = self.build_entity()
            self.before_save(entity, True)
            self.check_photo()
            if self.repo.HAS_PHOTO:
                self.repo.insert(entity, photo=self.current_photo())
            else:
                self.repo.insert(entity)
        if self._run(action, "The record was saved."):
            self.clear_form()

    def update_record(self):
        if self.selected_id is None:
            QMessageBox.information(self, "Update", "Select a record in the table first.")
            return

        def action():
            entity = self.build_entity(self.selected_id)
            self.before_save(entity, False)
            picker = self.form.photo_picker()
            if self.repo.HAS_PHOTO and picker is not None and picker.changed:
                self.repo.update(entity, photo=picker.photo_bytes())      # only a NEW photo is written
            else:
                self.repo.update(entity)
        self._run(action, "The record was updated.")

    def delete_record(self):
        if self.selected_id is None:
            QMessageBox.information(self, "Delete", "Select a record in the table first.")
            return
        answer = QMessageBox.question(self, "Delete", "Delete the selected record permanently?",
                                      QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No)
        if answer != QMessageBox.StandardButton.Yes:
            return
        if self._run(lambda: self.repo.delete(self.selected_id), "The record was deleted."):
            self.clear_form()

    def _error(self, message):
        QMessageBox.critical(self, "Operation refused", message)
