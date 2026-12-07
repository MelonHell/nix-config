import QtQuick
import qs.design
import qs.services

RecursiveMenu {
    id: branch
    required property ApplicationMenu application
    required property int nodeId
    required property int generation
    adapter: DBusMenuAdapter {
        populatedMenu: branch
        application: branch.application
        nodeId: branch.nodeId
        generation: branch.generation
    }
}
