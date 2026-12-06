pragma Singleton
import QtCore

Settings {
    location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/quickshell/new-ui/shell.ini"
    property string language: "ru"
    property bool highContrast: false
}
