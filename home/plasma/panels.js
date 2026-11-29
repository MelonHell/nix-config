// Plasma runs this both at login (via plasma-manager) and when applying the Tahoe layout.
(() => {
    const menu = "org.kde.mac.tahoe.liquid.globalmenu";
    const tasks = "org.kde.mac.tahoe.liquid.icontasks";
    const colorizer = "luisbocanegra.panel.colorizer";
    const kde = "org.kde.plasma.";
    const tahoe = "org.kde.mac-tahoe-liquid-kde.";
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
        ...["acrylicglass", "notifications", "bluetooth", "wifi", "battery"].map(id => [tahoe + id]),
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

    if (screenCount < 1) throw new Error("No screens available for the Tahoe layout");
    const screens = new Set(Array.from({ length: screenCount }, (_, i) => i));
    for (const desktop of desktops()) {
        const screen = screenOf(desktop);
        if (screen >= 0) screens.add(screen);
    }
    for (const [id] of topWidgets.concat(dockWidgets)) {
        if (!knownWidgetTypes.includes(id)) throw new Error("Missing Tahoe panel widget: " + id);
    }

    const created = [];
    const replaced = [];
    try {
        for (const screen of screens) {
            let bar = findPanel(screen, "top", menu);
            if (!bar) {
                bar = new Panel("org.kde.panel");
                created.push(bar);
                const view = ConfigFile(views, "Panel " + bar.id);
                view.writeEntry("panelOpacity", 1);
                view.writeEntry("floatingApplets", 1);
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
            for (const widget of bar.widgets(menu)) {
                widget.currentConfigGroup = ["Appearance"];
                widget.writeConfig("menuIconPreset", "distro");
            }
        }

        const docks = old.filter(panel => panel.location === "bottom" && panel.widgets(tasks).length);
        let dock = docks.find(panel => screenOf(panel) === 0) || docks[0];
        // Only migrate a stock taskbar when installing Tahoe for the first time.
        const previous = dock ? docks : old.filter(panel =>
            panel.location === "bottom" && panel.widgets(kde + "icontasks").length);
        if (!dock) {
            dock = new Panel("org.kde.panel");
            created.push(dock);
            ConfigFile(views, "Panel " + dock.id).writeEntry("panelOpacity", 2);
            dock.location = "bottom";
            dock.screen = 0;
            dock.alignment = "center";
            dock.lengthMode = "fit";
            dock.floating = true;
            dock.height = 68;
            addWidgets(dock, dockWidgets);
        }
        if (dock.screen < 0) dock.screen = 0;
        dock.hiding = "dodgewindows";

        const taskWidget = dock.widgets(tasks)[0];
        taskWidget.currentConfigGroup = ["General"];
        taskWidget.writeConfig("macOSDockIcons", false);

        const duplicates = previous.filter(panel => panel.id !== dock.id);
        if (duplicates.length) {
            const pins = new Set();
            const sources = previous.includes(dock) ? [dock, ...duplicates] : duplicates;
            for (const panel of sources) {
                const widget = panel.widgets(tasks)[0] || panel.widgets(kde + "icontasks")[0];
                widget.currentConfigGroup = ["General"];
                for (const launcher of widget.readConfig("launchers", [])) pins.add(launcher);
            }
            taskWidget.writeConfig("launchers", Array.from(pins));
            replaced.push(...duplicates);
        }
    } catch (error) {
        for (const panel of created) panel.remove();
        throw error;
    }
    for (const panel of replaced) panel.remove();
})();
