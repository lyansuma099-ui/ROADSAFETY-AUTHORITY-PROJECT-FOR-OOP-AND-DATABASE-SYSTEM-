"""Photo capture for drivers, vehicles and licenses.

PhotoPicker is a small widget that shows a preview and offers two ways to get a photo:
  * "Take photo"   - opens the webcam (PyQt6 QtMultimedia) and captures a snapshot
  * "Choose file"  - picks an existing picture (use this when the computer has no camera)
The picture is always converted to a JPEG of at most 480 x 480 pixels, so every photo is small
(about 30-60 KB) and the same format.  The database stores it in a BYTEA column.
"""
from PyQt6.QtCore import QBuffer, QByteArray, QIODevice, Qt
from PyQt6.QtGui import QImage, QPixmap
from PyQt6.QtWidgets import (QDialog, QFileDialog, QHBoxLayout, QLabel, QMessageBox, QPushButton, QVBoxLayout,
                             QWidget)

try:                                                   # the camera is optional: without it only "Choose file" is offered
    from PyQt6.QtMultimedia import QCamera, QImageCapture, QMediaCaptureSession, QMediaDevices
    from PyQt6.QtMultimediaWidgets import QVideoWidget
    CAMERA_SUPPORT = True
except ImportError:                                    # pragma: no cover
    CAMERA_SUPPORT = False

MAX_SIDE = 480
PREVIEW = 170


def image_to_jpeg(image):
    """QImage -> JPEG bytes (scaled down so the longest side is at most MAX_SIDE pixels)."""
    if image.isNull():
        raise ValueError("The picture could not be read.")
    if max(image.width(), image.height()) > MAX_SIDE:
        image = image.scaled(MAX_SIDE, MAX_SIDE, Qt.AspectRatioMode.KeepAspectRatio,
                             Qt.TransformationMode.SmoothTransformation)
    data = QByteArray()
    buffer = QBuffer(data)
    buffer.open(QIODevice.OpenModeFlag.WriteOnly)
    image.save(buffer, "JPEG", 85)
    buffer.close()
    return bytes(data)


class CameraDialog(QDialog):
    """Live camera view with a Capture button.  After exec() == Accepted, .image holds the snapshot."""

    def __init__(self, parent=None, title="Take a photo"):
        super().__init__(parent)
        self.setWindowTitle(title)
        self.resize(560, 480)
        self.image = None
        devices = QMediaDevices.videoInputs()
        if not devices:
            raise RuntimeError("No camera was found on this computer.")
        self._camera = QCamera(devices[0])
        self._session = QMediaCaptureSession()
        self._capture = QImageCapture()
        self._video = QVideoWidget()
        self._session.setCamera(self._camera)
        self._session.setImageCapture(self._capture)
        self._session.setVideoOutput(self._video)
        self._capture.imageCaptured.connect(self._on_captured)
        self._capture.errorOccurred.connect(self._on_error)
        self._camera.errorOccurred.connect(self._on_camera_error)

        self._hint = QLabel("Ask the person to look at the camera, then press Capture.")
        self._button = QPushButton("Capture")
        self._button.clicked.connect(lambda *_: self._capture.capture())
        cancel = QPushButton("Cancel")
        cancel.setObjectName("Secondary")
        cancel.clicked.connect(self.reject)
        buttons = QHBoxLayout()
        buttons.addWidget(self._button)
        buttons.addWidget(cancel)
        layout = QVBoxLayout(self)
        layout.addWidget(self._video, 1)
        layout.addWidget(self._hint)
        layout.addLayout(buttons)
        self._camera.start()

    def _on_captured(self, _request_id, image):
        self.image = image
        self._camera.stop()
        self.accept()

    def _on_error(self, _request_id, _error, message):
        self._hint.setText(f"Capture failed: {message}")

    def _on_camera_error(self, _error, message):
        self._hint.setText(f"Camera problem: {message}. Close this window and use 'Choose file' instead.")

    def done(self, result):
        try:
            self._camera.stop()
        except Exception:                              # pragma: no cover
            pass
        super().done(result)


class PhotoPicker(QWidget):
    """Preview + buttons.  photo_bytes() returns the JPEG (or None); changed tells if the user picked a new one."""

    def __init__(self, caption="Photo"):
        super().__init__()
        self.caption = caption
        self._bytes = None
        self.changed = False
        self.preview = QLabel("No photo yet")
        self.preview.setFixedSize(PREVIEW, PREVIEW)
        self.preview.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self.preview.setStyleSheet("border: 2px dashed #9aa5ad; background: #f7f9fa; color: #5f6b73;")
        self.btn_camera = QPushButton("Take photo")
        self.btn_file = QPushButton("Choose file")
        self.btn_file.setObjectName("Secondary")
        self.btn_remove = QPushButton("Remove")
        self.btn_remove.setObjectName("Secondary")
        self.btn_camera.clicked.connect(self.take_photo)
        self.btn_file.clicked.connect(self.choose_file)
        self.btn_remove.clicked.connect(self.remove_photo)
        self.btn_camera.setEnabled(CAMERA_SUPPORT)
        buttons = QHBoxLayout()
        for button in (self.btn_camera, self.btn_file, self.btn_remove):
            buttons.addWidget(button)
        layout = QVBoxLayout(self)
        layout.setContentsMargins(0, 0, 0, 0)
        layout.addWidget(self.preview)
        layout.addLayout(buttons)

    # ---------------------------------------------------------------- reading / writing
    def photo_bytes(self):
        return self._bytes

    def set_photo(self, data, changed=False):
        """Show a photo (bytes) or clear the preview (None)."""
        self._bytes = bytes(data) if data else None
        self.changed = bool(changed and self._bytes)
        if self._bytes:
            pixmap = QPixmap()
            pixmap.loadFromData(self._bytes)
            self.preview.setPixmap(pixmap.scaled(PREVIEW, PREVIEW, Qt.AspectRatioMode.KeepAspectRatio,
                                                 Qt.TransformationMode.SmoothTransformation))
        else:
            self.preview.setPixmap(QPixmap())
            self.preview.setText("No photo yet")

    # ---------------------------------------------------------------- user actions
    def take_photo(self):
        try:
            dialog = CameraDialog(self, f"Take a photo - {self.caption}")
        except Exception as exc:
            QMessageBox.warning(self, "Camera", f"{exc}\n\nUse 'Choose file' to pick a picture instead.")
            return
        if dialog.exec() and dialog.image is not None:
            self._use_image(dialog.image)

    def choose_file(self):
        path, _ = QFileDialog.getOpenFileName(self, f"Choose a photo - {self.caption}", "",
                                              "Pictures (*.jpg *.jpeg *.png *.bmp)")
        if path:
            self._use_image(QImage(path))

    def remove_photo(self):
        self.set_photo(None)
        self.changed = False

    def _use_image(self, image):
        try:
            self.set_photo(image_to_jpeg(image), changed=True)
        except ValueError as exc:
            QMessageBox.warning(self, "Photo", str(exc))


def show_license_card(parent, info, photo):
    """A simple license card: the holder's photo next to the license details (so someone else can verify the holder)."""
    dialog = QDialog(parent)
    dialog.setWindowTitle("License card")
    picture = QLabel("No photo")
    picture.setFixedSize(PREVIEW + 40, PREVIEW + 60)
    picture.setAlignment(Qt.AlignmentFlag.AlignCenter)
    picture.setStyleSheet("border: 2px solid #0b6e4f; background: white;")
    if photo:
        pixmap = QPixmap()
        pixmap.loadFromData(photo)
        picture.setPixmap(pixmap.scaled(PREVIEW + 36, PREVIEW + 56, Qt.AspectRatioMode.KeepAspectRatio,
                                        Qt.TransformationMode.SmoothTransformation))
    lines = [("License no.", info.get("license_number")), ("Holder", info.get("driver_name")),
             ("National ID", info.get("national_id")), ("Category", info.get("category_code")),
             ("Issued", info.get("issue_date")), ("Expires", info.get("expiry_date")), ("Status", info.get("status"))]
    text = QLabel("<br>".join(f"<b>{name}:</b> {value}" for name, value in lines))
    row = QHBoxLayout()
    row.addWidget(picture)
    row.addWidget(text, 1)
    close = QPushButton("Close")
    close.clicked.connect(dialog.accept)
    layout = QVBoxLayout(dialog)
    layout.addWidget(QLabel("<h3>Road Safety Authority - Driving License</h3>"))
    layout.addLayout(row)
    layout.addWidget(close)
    dialog.exec()
