#!/bin/bash

if [ "$1" = "up" ]; then
    brightnessctl set +5%
else
    brightnessctl set 5%-
fi

RAW=$(brightnessctl get)
MAX=$(brightnessctl max)

# ✅ bash arithmetic فقط — يحول لنسبة من 0 إلى 100 ثم يقسم
VAL=$(awk "BEGIN { printf \"%.4f\", $RAW / $MAX }")

qs ipc call osd showBrightness "$VAL"
