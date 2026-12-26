// Canary for tests/qml-gate.py: valid syntax. Must be classified as valid.
import QtQuick

Item {
    id: root

    property int count: 0

    function bump() {
        root.count += 1;
    }
}
