{ pkgs, ... }:

{
  imports = [ ./preview-vm.nix ];

  nixpkgs.hostPlatform = "x86_64-linux";
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;
  users.users.melonhell.isNormalUser = true;

  environment.systemPackages = [
    pkgs.quickshell
    (pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/new-ui-preview-panel.js" ''
      for (const panel of panels()) {
        if (panel.location === "bottom" && panel.widgets("org.kde.plasma.kickoff").length
            && panel.widgets("org.kde.plasma.systemtray").length) {
          panel.location = "top";
        }
      }
    '')
  ];
  environment.etc."xdg/quickshell/new-ui".source = ../home/plasma/quickshell;
  systemd.user.services.new-ui-dock = {
    description = "Shared Quickshell dock";
    # KDE resolves launchers with TryExec against the graphical session's PATH.
    enableDefaultPath = false;
    partOf = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    wantedBy = [ "plasma-workspace-wayland.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.quickshell}/bin/qs -p /etc/xdg/quickshell/new-ui";
      Restart = "on-failure";
    };
  };

  system.stateVersion = "26.11";
}
