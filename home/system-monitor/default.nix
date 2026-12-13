{
  xdg.dataFile."plasma-systemmonitor" = {
    source = ./pages;
    recursive = true;
  };

  programs.plasma.configFile.systemmonitorrc.General = {
    hiddenPages = "overview.page,history.page";
    pageOrder = "dashboard.page,overview.page,applications.page,history.page,processes.page,cpu.page,ram.page,gpu.page,disks.page,network.page";
    startPage = "dashboard.page";
  };
}
