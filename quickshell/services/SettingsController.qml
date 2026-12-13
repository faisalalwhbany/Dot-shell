pragma Singleton
import Quickshell

Singleton {
    signal openRequested(int section)

    function open(section) {
        openRequested(section === undefined ? -1 : section)
    }
}