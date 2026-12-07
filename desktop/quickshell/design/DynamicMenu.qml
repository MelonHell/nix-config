import QtQuick

// Builds one delegate per model entry and inserts it into a menu (items) or a menu bar (submenus).
Instantiator {
    id: dynamic
    required property QtObject host
    // Position of the first built entry among the host's own entries.
    property int offset: 0
    property bool submenus: false

    onObjectAdded: (index, object) => submenus ? host.insertMenu(offset + index, object) : host.insertItem(offset + index, object)
    onObjectRemoved: (index, object) => submenus ? host.removeMenu(object) : host.removeItem(object)
}
