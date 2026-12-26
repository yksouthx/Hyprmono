// Canary for tests/qml-gate.py: valid syntax, import that cannot resolve.
// Must be classified as a missing dependency, not as a source failure.
import QtQuick
import OnyxGateNoSuchModule 1.0

Item {
    Rectangle {
        width: 10
        height: 10
    }
}
