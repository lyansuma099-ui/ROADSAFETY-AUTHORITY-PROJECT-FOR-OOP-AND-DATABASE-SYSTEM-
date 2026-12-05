"""Reusable form widgets."""
from dataclasses import dataclass
from datetime import date, datetime
from decimal import Decimal
from typing import Any, Callable, Optional, Sequence, Union

from PyQt6.QtCore import QDate, Qt
from PyQt6.QtWidgets import (QCheckBox, QComboBox, QDateEdit, QFormLayout, QGroupBox, QLineEdit, QSpinBox)

from .photo import PhotoPicker


@dataclass
class FieldSpec:
    """Describes ONE input of a form.  key = database column name used by the model."""
    key: str
    label: str
    kind: str = "text"            # text | optint | int | date | choice | password | check | photo
    required: bool = True
    choices: Optional[Union[Sequence, Callable]] = None     # list of (value, label) or a function returning it
    minimum: int = 0
    maximum: int = 100
    default: Any = None
    insert_only: bool = False     # editable only while creating a new record
    placeholder: str = ""


def format_value(value):
    """Text shown in a table cell."""
    if value is None:
        return ""
    if isinstance(value, bool):
        return "Yes" if value else "No"
    if isinstance(value, Decimal):
        return f"{value:,.2f}"
    if isinstance(value, datetime):
        return value.strftime("%Y-%m-%d %H:%M")
    if isinstance(value, date):
        return value.isoformat()
    return str(value)


class FormPanel(QGroupBox):
    """Builds a form from a list of FieldSpec objects and reads / writes it as a dict."""

    def __init__(self, title, fields):
        super().__init__(title)
        self._fields = list(fields)
        self._widgets = {}
        layout = QFormLayout(self)
        layout.setLabelAlignment(Qt.AlignmentFlag.AlignRight)
        for spec in self._fields:
            widget = self._make_widget(spec)
            self._widgets[spec.key] = widget
            label = spec.label + (" *" if spec.required and spec.kind not in ("check", "password") else "")
            layout.addRow(label, widget)
        self.reload_choices()
        self.clear()

    # ------------------------------------------------------------------ building
    @staticmethod
    def _make_widget(spec):
        if spec.kind == "photo":
            return PhotoPicker(spec.label)
        if spec.kind == "date":
            w = QDateEdit()
            w.setCalendarPopup(True)
            w.setDisplayFormat("yyyy-MM-dd")
            return w
        if spec.kind == "int":
            w = QSpinBox()
            w.setRange(spec.minimum, spec.maximum)
            return w
        if spec.kind == "choice":
            return QComboBox()
        if spec.kind == "check":
            return QCheckBox("Yes")
        w = QLineEdit()
        w.setPlaceholderText(spec.placeholder)
        if spec.kind == "password":
            w.setEchoMode(QLineEdit.EchoMode.Password)
        return w

    def reload_choices(self):
        """(Re)fill every combo box, keeping the current selection."""
        for spec in self._fields:
            if spec.kind != "choice":
                continue
            combo = self._widgets[spec.key]
            current = combo.currentData()
            options = spec.choices() if callable(spec.choices) else list(spec.choices or [])
            combo.clear()
            if spec.required and spec.default is None:
                combo.addItem("-- choose --", None)
            for value, text in options:
                combo.addItem(text, value)
            index = combo.findData(current)
            combo.setCurrentIndex(index if index >= 0 else 0)

    # ------------------------------------------------------------------ reading / writing
    def get_data(self):
        data = {}
        for spec in self._fields:
            w = self._widgets[spec.key]
            if spec.kind == "date":
                data[spec.key] = w.date().toPyDate()
            elif spec.kind == "int":
                data[spec.key] = w.value()
            elif spec.kind == "optint":
                text = w.text().strip()
                data[spec.key] = int(text) if text.lstrip("-").isdigit() else (None if not text else text)
            elif spec.kind == "choice":
                data[spec.key] = w.currentData()
            elif spec.kind == "check":
                data[spec.key] = w.isChecked()
            elif spec.kind == "photo":
                data[spec.key] = w.photo_bytes()
            else:
                data[spec.key] = w.text().strip()
        return data

    # ------------------------------------------------------------------ photo helpers
    def photo_key(self):
        """Key of the photo field, or None when the form has none."""
        return next((s.key for s in self._fields if s.kind == "photo"), None)

    def photo_picker(self):
        key = self.photo_key()
        return self._widgets[key] if key else None

    def widget(self, key):
        return self._widgets[key]

    def set_data(self, values):
        for spec in self._fields:
            if spec.key not in values or spec.kind == "photo":      # photos are loaded separately (set_photo)
                continue
            value, w = values[spec.key], self._widgets[spec.key]
            if spec.kind == "date":
                d = value if isinstance(value, date) else date.fromisoformat(str(value)[:10])
                w.setDate(QDate(d.year, d.month, d.day))
            elif spec.kind == "int":
                w.setValue(int(value or 0))
            elif spec.kind == "choice":
                index = w.findData(value)
                if index < 0 and value is not None:
                    w.addItem(str(value), value)              # value that is not offered (e.g. 'Paid')
                    index = w.findData(value)
                w.setCurrentIndex(max(index, 0))
            elif spec.kind == "check":
                w.setChecked(bool(value))
            elif spec.kind == "password":
                w.setText("")
            else:
                w.setText("" if value is None else str(value))

    def clear(self):
        for spec in self._fields:
            w = self._widgets[spec.key]
            if spec.kind == "date":
                d = spec.default or date.today()
                w.setDate(QDate(d.year, d.month, d.day))
            elif spec.kind == "int":
                w.setValue(spec.default if spec.default is not None else spec.minimum)
            elif spec.kind == "choice":
                w.setCurrentIndex(0)
            elif spec.kind == "check":
                w.setChecked(True if spec.default is None else bool(spec.default))
            elif spec.kind == "photo":
                w.set_photo(None)
            else:
                w.setText("" if spec.default is None else str(spec.default))
        self.set_editing_existing(False)

    def set_editing_existing(self, existing):
        """Fields marked insert_only can only be changed while creating a new record."""
        for spec in self._fields:
            if spec.insert_only:
                self._widgets[spec.key].setEnabled(not existing)

    def set_read_only(self, read_only):
        self.setEnabled(not read_only)
