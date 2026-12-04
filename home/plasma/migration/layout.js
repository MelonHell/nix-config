(() => {
    const containments = ConfigFile("plasma-org.kde.plasma.desktop-appletsrc", "Containments");
    const kde = "org.kde.plasma.";
    const stockWidgets = ["kickoff", "pager", "icontasks", "marginsseparator", "systemtray",
        "digitalclock", "showdesktop"].map(name => kde + name);

    for (const panel of panels()) {
        // Saved applet IDs remain readable when the old widgets are uninstalled.
        const applets = ConfigFile(ConfigFile(containments, String(panel.id)), "Applets");
        const plugins = applets.groupList.map(id => ConfigFile(applets, id).readEntry("plugin"));
        const tahoe = plugins.includes("org.kde.mac.tahoe.liquid.globalmenu")
            || plugins.includes("org.kde.mac.tahoe.liquid.icontasks");
        const coreWidgets = plugins.filter(plugin => plugin !== kde + "kimpanel");
        const stock = panel.type === "org.kde.panel" && ["bottom", "top"].includes(panel.location)
            && coreWidgets.length === stockWidgets.length
            && stockWidgets.every(plugin => coreWidgets.includes(plugin));
        if (tahoe || stock) panel.remove();
    }

    for (const desktop of desktops()) {
        if (desktop.wallpaperPlugin !== "org.kde.image") continue;
        const wallpaper = ["Wallpaper", "org.kde.image", "General"];
        desktop.currentConfigGroup = wallpaper;
        if (desktop.readConfig("Image", "") !== "file:///etc/xdg/sequoia-reference/sunrise.png") continue;

        // Notify a running wallpaper plugin, then let the theme provide the default image.
        desktop.writeConfig("Image", "");
        let image = ConfigFile(containments, String(desktop.id));
        for (const group of wallpaper) image = ConfigFile(image, group);
        image.deleteEntry("Image");
        desktop.reloadConfig();
    }
})();
