#!/usr/bin/env python3
import json
import os
import sys
import threading

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

AGENT_PATH = "/org/quickshell/bt/agent"
BUS_NAME = "org.bluez"

pending_event = threading.Event()
user_response = {"accepted": False, "pin": ""}


def emit(payload):
    print(json.dumps(payload, ensure_ascii=False), flush=True)


def get_device_info(bus, device_path):
    try:
        obj = bus.get_object(BUS_NAME, device_path)
        props = dbus.Interface(obj, "org.freedesktop.DBus.Properties")
        name = str(props.Get("org.bluez.Device1", "Alias"))
        addr = str(props.Get("org.bluez.Device1", "Address"))
        return name, addr
    except Exception:
        return "Bluetooth Device", ""


class PairingAgent(dbus.service.Object):
    def __init__(self, bus, path):
        super().__init__(bus, path)
        self.bus = bus

    def _wait_user(self, req_type, device_path, passkey=""):
        name, addr = get_device_info(self.bus, device_path)
        pending_event.clear()
        user_response["accepted"] = False
        user_response["pin"] = ""

        emit({
            "event": "request",
            "type": req_type,
            "device": device_path,
            "name": name,
            "address": addr,
            "passkey": str(passkey).zfill(6) if passkey != "" else "",
        })

        # انتظار رد المستخدم لمدة 35 ثانية كحد أقصى
        if not pending_event.wait(timeout=35) or not user_response["accepted"]:
            emit({"event": "cleared"})
            raise dbus.exceptions.DBusException(
                "org.bluez.Error.Rejected", "Pairing rejected or timed out"
            )
        emit({"event": "cleared"})

    @dbus.service.method("org.bluez.Agent1", in_signature="", out_signature="")
    def Release(self):
        emit({"event": "cleared"})

    @dbus.service.method("org.bluez.Agent1", in_signature="os", out_signature="")
    def AuthorizeService(self, device, uuid):
        return

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="s")
    def RequestPinCode(self, device):
        self._wait_user("pin", device)
        return user_response["pin"] or "0000"

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="u")
    def RequestPasskey(self, device):
        self._wait_user("passkey", device)
        try:
            return dbus.UInt32(int(user_response["pin"]))
        except ValueError:
            return dbus.UInt32(0)

    @dbus.service.method("org.bluez.Agent1", in_signature="ouq", out_signature="")
    def DisplayPasskey(self, device, passkey, entered):
        name, addr = get_device_info(self.bus, device)
        emit({
            "event": "display",
            "name": name,
            "address": addr,
            "passkey": str(passkey).zfill(6),
        })

    @dbus.service.method("org.bluez.Agent1", in_signature="os", out_signature="")
    def DisplayPinCode(self, device, pincode):
        name, addr = get_device_info(self.bus, device)
        emit({
            "event": "display",
            "name": name,
            "address": addr,
            "passkey": str(pincode),
        })

    @dbus.service.method("org.bluez.Agent1", in_signature="ou", out_signature="")
    def RequestConfirmation(self, device, passkey):
        self._wait_user("confirm", device, passkey)

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="")
    def RequestAuthorization(self, device):
        self._wait_user("authorize", device)

    @dbus.service.method("org.bluez.Agent1", in_signature="", out_signature="")
    def Cancel(self):
        user_response["accepted"] = False
        pending_event.set()
        emit({"event": "cleared"})


def stdin_reader():
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            cmd = json.loads(line)
            action = cmd.get("action")
            if action == "accept":
                user_response["accepted"] = True
                user_response["pin"] = str(cmd.get("pin", ""))
                pending_event.set()
            elif action == "reject":
                user_response["accepted"] = False
                pending_event.set()
        except Exception:
            pass


def main():
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()

    agent = PairingAgent(bus, AGENT_PATH)
    obj = bus.get_object(BUS_NAME, "/org/bluez")
    manager = dbus.Interface(obj, "org.bluez.AgentManager1")

    manager.RegisterAgent(AGENT_PATH, "KeyboardDisplay")
    manager.RequestDefaultAgent(AGENT_PATH)
    emit({"event": "ready"})

    t = threading.Thread(target=stdin_reader, daemon=True)
    t.start()

    loop = GLib.MainLoop()
    loop.run()


if __name__ == "__main__":
    main()