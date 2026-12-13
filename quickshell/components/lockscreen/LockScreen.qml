import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

Scope {
    LockContext {
        id: lockContext
        onUnlocked: {
            lock.locked = false
            IdleService.locked = false
            IdleService.dimmed = false
            IdleService.screenOff = false
        }
    }

    WlSessionLock {
        id: lock
        locked: false
        onLockedChanged: {
            IdleService.locked = locked
            if (locked) {
                lockContext.startFingerprint()
            } else {
                IdleService.dimmed = false
                IdleService.screenOff = false
                lockContext.stopFace()
                IdleService._rearmMonitors()
            }
        }

        WlSessionLockSurface {
            LockSurface {
                anchors.fill: parent
                context: lockContext
            }
        }
    }

    IpcHandler {
        target: "lockscreen"
        function lock() {
            lockContext.resetState()
            lock.locked = true
            IdleService.locked = true
        }
        function unlock() {
            lockContext.resetState()
            lock.locked = false
            IdleService.locked = false
        }
        function toggle() {
            lockContext.resetState()
            lock.locked = !lock.locked
            IdleService.locked = lock.locked
        }
        function isLocked(): bool {
            return lock.locked
        }
    }
}