#!/usr/bin/env python3
import sys
import json
import os
import subprocess
import time

if len(sys.argv) != 6:
    sys.exit(1)

g60, g250, g1k, g4k, g16k = map(float, sys.argv[1:6])

data = {
    "output": {
        "plugins_order": ["equalizer#1"],
        "equalizer#1": {
            "num-bands": 5,
            "split-channels": False,
            "left": {
                "band0": {"frequency": 60.0, "gain": g60, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band1": {"frequency": 250.0, "gain": g250, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band2": {"frequency": 1000.0, "gain": g1k, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band3": {"frequency": 4000.0, "gain": g4k, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band4": {"frequency": 16000.0, "gain": g16k, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0}
            },
            "right": {
                "band0": {"frequency": 60.0, "gain": g60, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band1": {"frequency": 250.0, "gain": g250, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band2": {"frequency": 1000.0, "gain": g1k, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band3": {"frequency": 4000.0, "gain": g4k, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0},
                "band4": {"frequency": 16000.0, "gain": g16k, "mode": "Bell", "type": "Bell", "q": 4.36, "width": 4.0}
            }
        }
    }
}

file_path = os.path.expanduser("~/.local/share/easyeffects/output/custom_qml.json")
os.makedirs(os.path.dirname(file_path), exist_ok=True)

with open(file_path, "w") as f:
    json.dump(data, f, indent=2)

# ✅ الحل: استخدم DBUS activation بدلاً من gapplication-service
subprocess.run(["gdbus", "call", "--session", 
                "--dest", "com.github.wwmm.easyeffects",
                "--object-path", "/com/github/wwmm/easyeffects",
                "--method", "load_preset", "custom_qml"], 
               capture_output=True)
