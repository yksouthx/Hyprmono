import QtQuick
import Quickshell
import "Calculator.js" as Calc
pragma Singleton

Singleton {
    id: root

    property string expression: ""
    property string lastResult: ""
    readonly property var evaluation: Calc.evaluate(root.expression)
    readonly property bool valid: root.evaluation.ok === true
    readonly property string display: root.valid ? Calc.format(root.evaluation.value) : (root.expression.length > 0 ? "…" : "0")
    readonly property string error: root.valid ? "" : (root.expression.length > 0 ? root.evaluation.error : "")

    function append(text) {
        root.expression += text;
    }

    function backspace() {
        root.expression = root.expression.slice(0, -1);
    }

    function clear() {
        root.expression = "";
        root.lastResult = "";
    }

    function equals() {
        if (!root.valid)
            return ;

        root.lastResult = root.display;
        root.expression = root.display;
    }

    function useLast() {
        if (root.lastResult)
            root.expression += root.lastResult;
    }
}
