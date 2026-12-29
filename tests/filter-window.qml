import QtQuick
import Quickshell
import "../hosts/omarchy/ui"

// The filter window stays on the screen above a bar, and never lies on its own
// button: a second click there closes it.
ShellRoot {
    id: root

    property int done: 0

    QtObject {
        id: view
        property string folderSortMode: "name"
        property bool folderShowReady: true
        property bool folderShowActive: true
        property bool folderShowErrors: true
        property bool folderShowPaused: true
        property bool folderShowUnknown: true
        function folderGroupVisible() {
            return true;
        }
    }

    component Case: FloatingWindow {
        id: window

        required property int buttonY
        required property bool roomBelow
        property real barBelow: 40

        visible: true
        implicitWidth: 600
        implicitHeight: 500

        BodyTabFoldersViewOptions {
            id: options
            x: 420
            y: window.buttonY
            controller: view
            resultCount: 3
            totalCount: 3
        }

        Timer {
            interval: 300
            running: true
            onTriggered: options.open()
        }

        Timer {
            interval: 900
            running: true
            onTriggered: {
                var popup = Array.from(options.resources).find(item => item.closePolicy !== undefined);
                var place = popup.contentItem.mapToItem(null, -popup.leftPadding, -popup.topPadding);
                var bottom = place.y + popup.height;
                var right = place.x + popup.width;
                root.check(bottom <= window.height - window.barBelow, "ends above the bar: " + bottom);
                root.check(window.roomBelow ? place.y >= options.y + options.height : right <= options.x, "leaves its button free: " + [place.x, place.y, right, bottom]);
                if (++root.done === 2) {
                    console.log("filter window tests passed");
                    Qt.quit();
                }
            }
        }
    }

    function check(value, message) {
        if (value)
            return;
        console.error(message);
        Qt.exit(1);
        throw new Error(message);
    }

    Case {
        buttonY: 20
        roomBelow: true
    }
    Case {
        buttonY: 300
        roomBelow: false
    }
}
