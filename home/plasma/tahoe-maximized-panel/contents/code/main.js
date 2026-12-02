// KWin combines the vertical (1) and horizontal (2) maximize flags.
const fullyMaximized = 3;

function hidesPanel(window) {
    return window.normalWindow && window.output && !window.minimized && !window.hidden
        && (window.fullScreen || window.maximizeMode === fullyMaximized)
        && (window.onAllDesktops || window.desktops.includes(workspace.currentDesktop))
        && (window.activities.length === 0 || window.activities.includes(workspace.currentActivity));
}

function evaluateInPlasma(script, callback) {
    callDBus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript", script, callback);
}

function updatePanels(showingDesktop) {
    const outputs = showingDesktop ? [] : workspace.windowList().filter(hidesPanel).map(window => window.output.name);

    const script = `
        const screens = new Set(${JSON.stringify(outputs)}.map(name => screenForConnector(name)));
        for (const panel of panels()) {
            // A disconnected panel keeps its former index, but has no PanelView in Plasma.
            const screen = panel.screen;
            if (panel.location !== "top" || screen < 0 || screen >= screenCount
                    || !panel.widgets("org.kde.mac.tahoe.liquid.globalmenu").length) continue;

            const mode = screens.has(screen) ? "autohide" : "none";
            if (panel.hiding !== mode) panel.hiding = mode;
        }
    `;
    evaluateInPlasma(script);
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

const layoutTimer = new QTimer();
layoutTimer.interval = 250;
let layoutAttempts = 0;
let layoutRevision = 0;

layoutTimer.timeout.connect(() => {
    if (--layoutAttempts === 0) layoutTimer.stop();

    const revision = layoutRevision;
    const outputs = Array.from(workspace.screens, output => output.name);
    if (outputs.length === 0) return;
    // KWin sees the display change before Plasma Shell updates its screen pool.
    const script = `(() => {
        const outputs = ${JSON.stringify(outputs)};
        if (screenCount !== outputs.length || outputs.some(name => screenForConnector(name) < 0)) return;
        const applied = ${panelLayout}
        if (applied) print("ready");
    })();`;
    evaluateInPlasma(script, result => {
        if (result !== "ready" || revision !== layoutRevision) return;
        layoutTimer.stop();
        scheduleUpdate();
    });
});

function scheduleLayout() {
    layoutRevision++;
    layoutAttempts = 20;
    layoutTimer.start();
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
    if (window.desktopWindow) scheduleLayout();
    if (window.normalWindow || window.dock) scheduleUpdate();
}

workspace.windowAdded.connect(watchWindow);
workspace.windowRemoved.connect(scheduleUpdate);
workspace.windowActivated.connect(scheduleUpdate);
workspace.currentDesktopChanged.connect(scheduleUpdate);
workspace.currentActivityChanged.connect(scheduleUpdate);
workspace.screensChanged.connect(scheduleLayout);
workspace.screenOrderChanged.connect(scheduleLayout);
workspace.windowList().forEach(watchWindow);
scheduleLayout();
