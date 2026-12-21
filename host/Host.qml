pragma Singleton
import QtQuick

// The shell tells bar widgets about the session lock, but not overlays. The
// bar button passes it on here, where the overlay binds to it.
QtObject {
    property bool sessionLocked: false
}
