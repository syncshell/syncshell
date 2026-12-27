import QtQuick
import qs.Ui

// Hovering moves the keyboard cursor only once the pointer really moved: a
// closed question or a changed layout can put a button under a resting one.
HoverHandler {
    id: root

    property var waiting: null
    readonly property PointerMoveGate gate: PointerMoveGate {}

    function offer(choose) {
        waiting = choose;
    }

    function rest() {
        waiting = null;
        gate.reset();
    }

    onPointChanged: {
        var moved = gate.moved(parent, point.position);
        if (!moved || !waiting)
            return;
        var choose = waiting;
        waiting = null;
        choose();
    }
}
