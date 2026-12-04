pragma Singleton
import QtQml

QtObject {
    readonly property var applications: ["Finder", "Launchpad", "Safari", "Messages", "Mail", "Maps",
        "Photos", "FaceTime", "Calendar", "Contacts", "Reminders", "Notes", "Freeform", "TV", "Music",
        "News", "App Store", "System Settings"]

    readonly property var running: ["Finder", "Photos", "Notes", "System Settings"]
}
