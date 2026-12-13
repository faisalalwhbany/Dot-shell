import json
import os
import pwd
import time
import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(HERE, "models")

DEFAULTS = {
    "enabled": True,
    "threshold": 0.45,
    "frames": 3,
    "timeout": 5,
    "retries": 3,
    "liveness": True,
    "battery_save": True,
    "auto_pause_battery": 15,
}

RANGES = {
    "threshold": (0.35, 0.65),
    "frames": (2, 6),
    "timeout": (3, 12),
    "retries": (0, 5),
    "auto_pause_battery": (5, 30),
}


def home():
    u = os.environ.get("PAM_USER")
    try:
        return pwd.getpwnam(u).pw_dir if u else os.path.expanduser("~")
    except KeyError:
        return os.path.expanduser("~")


def data_dir():
    return os.path.join(home(), ".local/share/qsface")


def device():
    with open(os.path.join(HERE, "device.txt")) as f:
        return f.read().strip()


def settings_path():
    return os.path.join(data_dir(), "settings.json")


def load_settings():
    s = dict(DEFAULTS)
    try:
        with open(settings_path()) as f:
            raw = json.load(f)
        for k in DEFAULTS:
            if k not in raw:
                continue
            if isinstance(DEFAULTS[k], bool):
                s[k] = bool(raw[k])
            else:
                lo, hi = RANGES[k]
                v = min(max(float(raw[k]), lo), hi)
                s[k] = round(v, 2) if k == "threshold" else int(round(v))
    except Exception:
        pass
    return s


def save_settings(s):
    os.makedirs(data_dir(), mode=0o700, exist_ok=True)
    tmp = settings_path() + ".tmp"
    with open(tmp, "w") as f:
        json.dump(s, f, indent=2)
    os.chmod(tmp, 0o600)
    os.replace(tmp, settings_path())


def is_battery_low(limit):
    try:
        base = "/sys/class/power_supply"
        for entry in os.listdir(base):
            if entry.startswith("BAT"):
                with open(os.path.join(base, entry, "status")) as fs:
                    if fs.read().strip() in ("Charging", "Full"):
                        return False
                with open(os.path.join(base, entry, "capacity")) as fc:
                    if int(fc.read().strip()) <= limit:
                        return True
    except Exception:
        pass
    return False


def models():
    det = cv2.FaceDetectorYN.create(
        os.path.join(MODELS, "face_detection_yunet_2023mar.onnx"), "", (640, 360), 0.82
    )
    rec = cv2.FaceRecognizerSF.create(
        os.path.join(MODELS, "face_recognition_sface_2021dec.onnx"), ""
    )
    return det, rec


def lit_frames(timeout):
    """يعيد الإطارات المضاءة بالأشعة تحت الحمراء مع تصفية الإطارات المعتمة."""
    cap = cv2.VideoCapture(device(), cv2.CAP_V4L2)
    if not cap.isOpened():
        return
    prev, t0 = None, time.time()
    try:
        while time.time() - t0 < timeout:
            ok, f = cap.read()
            if not ok:
                continue
            m = float(f.mean())
            if prev is not None and m > 15 and m > prev * 4.5:
                yield f
            prev = m
    finally:
        cap.release()


def check_pose_and_quality(face):
    """التحقق من أن الوجه مواجه للكاميرا بشكل طبيعي وليس بزاوية حادة أو بعيداً جداً."""
    w, h = face[2], face[3]
    if w < 65 or h < 65:
        return False, "TOO_FAR"

    # معالم الوجه: العين اليمنى (4,5)، العين اليسرى (6,7)، الأنف (8,9)
    re_x, le_x, nose_x = face[4], face[6], face[8]
    eye_dist = abs(le_x - re_x)
    if eye_dist < 20:
        return False, "BAD_ANGLE"

    # التحقق من تمركز الأنف أفقياً بين العينين
    nose_ratio = (nose_x - min(re_x, le_x)) / eye_dist
    if not (0.22 <= nose_ratio <= 0.78):
        return False, "TURN_FRONT"

    return True, "OK"


def extract_feature(det, rec, f):
    det.setInputSize((f.shape[1], f.shape[0]))
    _, faces = det.detect(f)
    if faces is None or len(faces) == 0:
        return None, "NO_FACE"
    if len(faces) > 1:
        return None, "MULTI_FACE"

    face = faces[0]
    ok, reason = check_pose_and_quality(face)
    if not ok:
        return None, reason

    aligned = rec.alignCrop(f, face)
    return rec.feature(aligned), "OK"