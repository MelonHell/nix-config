// KWin combines the vertical (1) and horizontal (2) maximize flags.
const fullyMaximized = 3;

function hidesPanel(window) {
    return window.normalWindow && window.output && !window.minimized && !window.hidden
        && (window.fullScreen || window.maximizeMode === fullyMaximized)
        && (window.onAllDesktops || window.desktops.includes(workspace.currentDesktop))
        && (window.activities.length === 0 || window.activities.includes(workspace.currentActivity));
}

function updatePanels(showingDesktop) {
    const screens = showingDesktop ? [] : workspace.windowList().filter(hidesPanel).map(window => {
        const { x, y } = window.output.geometry;
        return [x, y];
    });

    const script = `
        const screens = ${JSON.stringify(screens)};
        for (const panel of panels()) {
            if (panel.location !== "top" || panel.screen < 0
                    || !panel.widgets("org.kde.mac.tahoe.liquid.globalmenu").length) continue;

            const { x, y } = screenGeometry(panel.screen);
            const mode = screens.some(([left, top]) => left === x && top === y) ? "autohide" : "none";
            if (panel.hiding !== mode) panel.hiding = mode;
        }
    `;
    callDBus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript", script);
}

const updateTimer = new QTimer();
updateTimer.singleShot = true;
updateTimer.interval = 50;
updateTimer.timeout.connect(() => {
    callDBus("org.kde.KWin", "/KWin", "org.freedesktop.DBus.Properties", "Get",
        "org.kde.KWin", "showingDesktop", updatePanels);
});

function scheduleUpdate() {
    updateTimer.start();
}

function watchWindow(window) {
    if (window.normalWindow) {
        window.maximizedChanged.connect(scheduleUpdate);
        window.fullScreenChanged.connect(scheduleUpdate);
        window.minimizedChanged.connect(scheduleUpdate);
        window.hiddenChanged.connect(scheduleUpdate);
        window.outputChanged.connect(scheduleUpdate);
        window.desktopsChanged.connect(scheduleUpdate);
        window.activitiesChanged.connect(scheduleUpdate);
    }
    if (window.normalWindow || window.dock || window.desktopWindow) scheduleUpdate();
}

workspace.windowAdded.connect(watchWindow);
workspace.windowRemoved.connect(scheduleUpdate);
workspace.windowActivated.connect(scheduleUpdate);
workspace.currentDesktopChanged.connect(scheduleUpdate);
workspace.currentActivityChanged.connect(scheduleUpdate);
workspace.screensChanged.connect(scheduleUpdate);
workspace.windowList().forEach(watchWindow);
scheduleUpdate();
