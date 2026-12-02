// Plasma runs this at login, after display changes, and when applying the Tahoe layout.
(() => {
    // The screen pool can be ready before Plasma has restored its saved layout.
    const screens = Array.from({ length: screenCount }, (_, screen) => screen);
    const desktopScreens = new Set(desktops().map(desktop => desktop.screen));
    if (!screens.length || screens.some(screen => !desktopScreens.has(screen))) return false;

    const menu = "org.kde.mac.tahoe.liquid.globalmenu";
    const tasks = "org.kde.mac.tahoe.liquid.icontasks";
    const colorizer = "luisbocanegra.panel.colorizer";
    const kde = "org.kde.plasma.";
    const tahoe = "org.kde.mac-tahoe-liquid-kde.";
    const acrylicGlass = tahoe + "acrylicglass";
    const spacer = kde + "panelspacer";
    const trayItems = ["bluetooth", "brightness", "volume", "networkmanagement", "clipboard",
        "devicenotifier", "manage-inputmethod", "mediacontroller", "notifications", "keyboardindicator",
        "weather", "keyboardlayout", "printmanager", "cameraindicator", "vault", "battery"].map(id => kde + id);
    const topWidgets = [
        [colorizer, { configureFromAllWidgets: false, hideWidget: true,
            globalSettings: JSON.stringify({ nativePanel: {
                background: { enabled: true, opacity: 1, shadow: false }, floatingDialogs: true
            } }) }],
        [menu], [spacer],
        [kde + "systemtray", {
            shownItems: "", extraItems: "", iconSpacing: 3,
            knownItems: ["notifications", "bluetooth", "brightness", "volume"].map(id => kde + id).join(","),
            hiddenItems: trayItems.concat(["org.kde.kscreen", "org.kde.kdeconnect", "Arch-Update",
                "chrome_status_icon_1", "discord", "plasmashell_microphone", "steam", "spotify", "telegram", "slack"]).join(",")
        }],
        ...["notifications", "bluetooth", "wifi", "battery"].map(id => [tahoe + id]),
        [tahoe + "controlcenter", { statusOrderRevision: 3 }],
        [kde + "marginsseparator"], [spacer, { expanding: false, length: 1 }],
        [kde + "digitalclock", { autoFontAndSize: false, fontFamily: "SF Pro Text", fontSize: 10,
            fontWeight: 500, showDate: true, use24hFormat: 1, showSeconds: 0,
            dateDisplayFormat: "BesideTime", dateFormat: "custom", customDateFormat: "ddd MMM d" }, "Appearance"],
        [spacer, { expanding: false, length: 10 }]
    ];
    const dockWidgets = [
        [tahoe + "launcher", { icon: "view-app-grid" }], [tasks],
        [tahoe + "dockseparator"], [tahoe + "downloads"], [tahoe + "trashcan", { showSeparator: false }]
    ];

    function screenOf(panel) {
        if (panel.screen >= 0) return panel.screen;
        panel.currentConfigGroup = [];
        return Number(panel.readConfig("lastScreen", -1));
    }

    const old = panels();
    const views = ConfigFile("plasmashellrc", "PlasmaViews");
    function findPanel(screen, edge, widget) {
        return old.find(panel => screenOf(panel) === screen && panel.location === edge && panel.widgets(widget).length);
    }

    function addWidgets(panel, widgets) {
        for (const [id, settings, group] of widgets) {
            const widget = panel.addWidget(id);
            if (!widget) throw new Error("Plasma could not add " + id);
            widget.currentConfigGroup = [group || "General"];
            for (const [key, value] of Object.entries(settings || {})) widget.writeConfig(key, value);
        }
    }

    for (const [id] of topWidgets.concat(dockWidgets)) {
        if (!knownWidgetTypes.includes(id)) throw new Error("Missing Tahoe panel widget: " + id);
    }

    const created = [];
    const replaced = old.filter(panel => panel.type === "org.kde.panel" && panel.location === "floating"
        && screenOf(panel) < 0 && !panel.widgets().length);
    try {
        const docks = new Map();
        for (const dock of old.filter(panel => panel.location === "bottom" && panel.widgets(tasks).length)) {
            const screen = screenOf(dock);
            if (docks.has(screen)) replaced.push(dock);
            else docks.set(screen, dock);
        }
        // Reuse the previous movable dock on the primary screen during migration.
        if (!docks.has(0) && docks.size === 1) {
            const dock = docks.values().next().value;
            docks.clear();
            dock.screen = 0;
            docks.set(0, dock);
        }

        const stockTasks = kde + "icontasks";
        const stockDocks = docks.size ? [] : old.filter(panel =>
            panel.location === "bottom" && panel.widgets(stockTasks).length);
        const pinSources = docks.size ? [docks.get(0) || docks.values().next().value] : stockDocks;
        let savedPins = null;
        for (const panel of pinSources) {
            const widget = panel.widgets(tasks)[0] || panel.widgets(stockTasks)[0];
            widget.currentConfigGroup = ["General"];
            if (widget.configKeys.includes("launchers")) {
                if (!savedPins) savedPins = new Set();
                for (const pin of widget.readConfig("launchers", [])) savedPins.add(pin);
            }
        }

        for (const screen of screens) {
            const bars = old.filter(panel =>
                screenOf(panel) === screen && panel.location === "top" && panel.widgets(menu).length);
            let bar = bars[0];
            replaced.push(...bars.slice(1));
            if (!bar) {
                bar = new Panel("org.kde.panel");
                created.push(bar);
                ConfigFile(views, "Panel " + bar.id).writeEntry("floatingApplets", 1);
                bar.location = "top";
                bar.screen = screen;
                bar.lengthMode = "fill";
                bar.floating = false;
                bar.hiding = "none";
                bar.height = 30;
                addWidgets(bar, topWidgets);
                const legacy = findPanel(screen, "top", "org.quickbar.globalmenu");
                if (legacy) replaced.push(legacy);
            }
            if (bar.opacity !== "translucent") bar.opacity = "translucent";
            for (const widget of bar.widgets(acrylicGlass)) widget.remove();
            for (const widget of bar.widgets(menu)) {
                widget.currentConfigGroup = ["Appearance"];
                widget.writeConfig("menuIconPreset", "distro");
            }

            let dock = docks.get(screen);
            const needsDock = !dock;
            if (needsDock) {
                dock = new Panel("org.kde.panel");
                created.push(dock);
                ConfigFile(views, "Panel " + dock.id).writeEntry("panelOpacity", 2);
                dock.location = "bottom";
                dock.screen = screen;
                dock.alignment = "center";
                dock.lengthMode = "fit";
                dock.floating = true;
                dock.height = 68;
                addWidgets(dock, dockWidgets);
            }
            dock.hiding = "dodgewindows";
            const taskWidget = dock.widgets(tasks)[0];
            taskWidget.currentConfigGroup = ["General"];
            taskWidget.writeConfig("macOSDockIcons", false);
            taskWidget.writeConfig("showOnlyCurrentScreen", false);
            taskWidget.writeConfig("unhideOnAttention", false);
            if (needsDock && savedPins) {
                taskWidget.writeConfig("launchers", Array.from(savedPins));
            }
        }
        replaced.push(...stockDocks);
    } catch (error) {
        for (const panel of created) panel.remove();
        throw error;
    }
    for (const panel of replaced) panel.remove();
    return true;
})();
