function updateForegroundProcess(window) {
    if (!window || window.pid <= 0) {
        return;
    }

    const service = "org.melonhell.System76SchedulerFocus";
    callDBus(service, "/org/melonhell/System76SchedulerFocus", service,
             "SetForegroundProcess", window.pid | 0);
}

workspace.windowActivated.connect(updateForegroundProcess);
updateForegroundProcess(workspace.activeWindow);
