import QtQuick
import NewUi.Launcher
import Quickshell
import org.kde.taskmanager as TaskManager
import qs.services

Scope {
    id: search

    required property TaskService taskService
    property string query: ""
    property bool active: true
    property bool applicationsOnly: false

    readonly property string trimmedQuery: active ? query.trim() : ""
    readonly property string spotlightQuery: applicationsOnly ? "" : trimmedQuery
    readonly property bool searching: calculator.searching || files.searching
    readonly property var applications: DesktopEntries.applications.values
        .filter(app => !app.noDisplay)
        .map(app => ({
            id: "application:" + app.id,
            kind: "application",
            title: app.name,
            subtitle: app.genericName || app.comment,
            icon: app.icon || "application-x-executable",
            desktopId: app.id,
            keywords: [...app.keywords, app.genericName, app.comment, app.id]
        }))
        .sort((a, b) => a.title.localeCompare(b.title) || a.id.localeCompare(b.id))
    readonly property var results: rankedResults()

    property var windows: []
    readonly property var windowRoles: {
        const roles = TaskManager.AbstractTasksModel
        return [Qt.DisplayRole, Qt.DecorationRole, roles.AppName, roles.IsGroupParent, roles.IsWindow, roles.WinIdList]
    }

    SpotlightRunner {
        id: calculator
        request: search.spotlightQuery
        runnerId: "calculator"
        kind: "calculation"
        limit: 1
    }

    SpotlightRunner {
        id: files
        request: search.spotlightQuery
        runnerId: "baloosearch"
        kind: "file"
        limit: 8
    }

    function titleScore(title, term, words) {
        const name = title.toLocaleLowerCase()
        if (name === term) return 100
        if (name.startsWith(term)) return 90
        if (name.includes(term)) return 78

        const nameWords = name.split(/[\s.\-_/]+/)
        if (words.every(word => nameWords.some(part => part.startsWith(word)))) return 70
        if (words.every(word => name.includes(word))) return 60
        return 0
    }

    function rankedResults() {
        if (trimmedQuery === "") return []

        const term = trimmedQuery.toLocaleLowerCase().replace(/\s+/g, " ")
        const words = term.split(" ")
        const ranked = []
        for (const app of applications) {
            const metadata = app.keywords.join(" ").toLocaleLowerCase()
            const score = titleScore(app.title, term, words)
                || (words.every(word => metadata.includes(word) || app.title.toLocaleLowerCase().includes(word)) ? 48 : 0)
            if (score) ranked.push({ result: app, score })
        }
        if (!applicationsOnly) {
            for (const window of windows) {
                const score = titleScore(window.title, term, words) || (titleScore(window.subtitle, term, words) ? 56 : 0)
                if (score) ranked.push({ result: window, score: score - 3 })
            }
            for (const file of files.results) {
                const score = titleScore(file.title, term, words)
                ranked.push({ result: file, score: score ? score - 7 : 34 })
            }
            for (const calculation of calculator.results) ranked.push({ result: calculation, score: 110 })
        }

        ranked.sort((a, b) => b.score - a.score)
        return (applicationsOnly ? ranked : ranked.slice(0, 16)).map(item => item.result)
    }

    function windowRows() {
        const tasks = taskService.tasks
        const rows = []
        for (let row = 0; row < tasks.count; ++row) {
            for (const { index, uuid, title, app } of taskService.windowsAt(row)) {
                if (!title) continue

                rows.push({
                    index,
                    result: {
                        id: "window:" + uuid,
                        kind: "window",
                        title,
                        subtitle: app === title ? "" : app,
                        icon: tasks.data(index, Qt.DecorationRole) || "preferences-system-windows"
                    }
                })
            }
        }
        return rows
    }

    function refreshWindows() {
        windows = spotlightQuery === "" ? [] : windowRows().map(row => row.result)
    }

    onSpotlightQueryChanged: if (spotlightQuery === "" || windows.length === 0) Qt.callLater(refreshWindows)

    Connections {
        target: search.taskService.tasks
        enabled: search.spotlightQuery !== ""
        function onDataChanged(first, last, roles) {
            if (!roles.length || roles.some(role => search.windowRoles.includes(role)))
                Qt.callLater(search.refreshWindows)
        }
        function onRowsInserted() { Qt.callLater(search.refreshWindows) }
        function onRowsRemoved() { Qt.callLater(search.refreshWindows) }
        function onRowsMoved() { Qt.callLater(search.refreshWindows) }
        function onModelReset() { Qt.callLater(search.refreshWindows) }
        function onLayoutChanged() { Qt.callLater(search.refreshWindows) }
    }

    function activate(result): bool {
        switch (result?.kind) {
        case "application":
            return ApplicationLauncher.launch(result.desktopId)
        case "window": {
            const window = windowRows().find(row => row.result.id === result.id)
            if (!window) return false
            taskService.tasks.requestActivate(window.index)
            return true
        }
        case "file":
            return files.openFile(result.id)
        case "calculation":
            Quickshell.clipboardText = result.title
            return true
        }
        return false
    }
}
