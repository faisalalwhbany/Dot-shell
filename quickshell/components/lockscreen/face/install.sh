#!/usr/bin/env bash
# Run from anywhere:  ./face/install.sh   (as your normal user, NOT root)
set -euo pipefail

FACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCK_DIR="$(dirname "$FACE_DIR")"
PAM_DIR="$LOCK_DIR/pam"
MODELS="$FACE_DIR/models"
DATA="$HOME/.local/share/qsface"

[ "$(id -u)" -ne 0 ] || { echo "Do not run as root."; exit 1; }

echo "==> Checking dependencies"
python3 -c "import cv2, numpy; cv2.FaceDetectorYN, cv2.FaceRecognizerSF" 2>/dev/null \
  || { echo "Missing OpenCV with FaceRecognizerSF (Arch: sudo pacman -S python-opencv)"; exit 1; }
command -v v4l2-ctl >/dev/null || { echo "Missing v4l2-ctl (Arch: sudo pacman -S v4l-utils)"; exit 1; }

echo "==> Detecting IR (GREY) camera"
DEV=""
for d in /dev/video*; do
  if v4l2-ctl -d "$d" --list-formats 2>/dev/null | grep -qE "GREY|Y8 "; then
    for l in /dev/v4l/by-path/*; do
      [ "$(readlink -f "$l")" = "$(readlink -f "$d")" ] && DEV="$l" && break
    done
    [ -n "$DEV" ] || DEV="$d"
    break
  fi
done
[ -n "$DEV" ] || { echo "No GREY (IR) device found."; exit 1; }
echo "$DEV" > "$FACE_DIR/device.txt"
echo "    IR device: $DEV"

echo "==> Models"
mkdir -p "$MODELS"
BASE="https://github.com/opencv/opencv_zoo/raw/main/models"
fetch() {
  [ -s "$MODELS/$2" ] && return 0
  curl -fL --retry 2 -o "$MODELS/$2" "$BASE/$1/$2" \
    || { rm -f "$MODELS/$2"; echo "Download failed: $2 -- place it manually in $MODELS"; exit 1; }
}
fetch face_detection_yunet face_detection_yunet_2023mar.onnx
fetch face_recognition_sface face_recognition_sface_2021dec.onnx

echo "==> Permissions"
chmod 755 "$FACE_DIR/qs-face-auth" "$FACE_DIR/qs-face-enroll" "$FACE_DIR/install.sh"
chmod 644 "$FACE_DIR/qsface.py"
mkdir -p "$DATA" && chmod 700 "$DATA"
id -nG | tr ' ' '\n' | grep -qx video || echo "    WARNING: add yourself to 'video' group: sudo usermod -aG video $USER (then re-login)"

echo "==> Writing PAM config"
mkdir -p "$PAM_DIR"
cat > "$PAM_DIR/face.conf" <<EOF
auth sufficient pam_exec.so quiet $FACE_DIR/qs-face-auth
auth required   pam_deny.so
EOF
echo "    $PAM_DIR/face.conf"

if ! grep -q "^face/models/\|^models/" "$LOCK_DIR/.gitignore" 2>/dev/null && [ -d "$LOCK_DIR/.git" ]; then
  printf 'face/models/\nface/device.txt\n' >> "$LOCK_DIR/.gitignore"
fi

if [ ! -f "$DATA/me.npy" ]; then
  read -rp "Enroll your face now? [Y/n] " a
  case "${a:-Y}" in [nN]*) ;; *) "$FACE_DIR/qs-face-enroll" ;; esac
fi

echo "==> Self-test (look at the camera)"
if "$FACE_DIR/qs-face-auth"; then echo "    OK: match"; else echo "    No match (exit=$?). Retry or lower THRESH in qs-face-auth."; fi
echo "Done. Set faceEnabled: true in LockContext.qml."
