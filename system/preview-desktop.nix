{ pkgs, ... }:

{
  imports = [ ./preview-vm.nix ];

  nixpkgs.hostPlatform = "x86_64-linux";
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;
  users.users.melonhell.isNormalUser = true;

  environment.systemPackages = [
    (pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; })
    (pkgs.writeShellScriptBin "dock-indicators" ''
      exec ${
        pkgs.python3.withPackages (ps: [ ps.dbus-next ])
      }/bin/python3 ${../home/plasma/quickshell/indicators.py}
    '')
    pkgs.quickshell
    (pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/new-ui-sequoia-wallpaper.js" (
      builtins.readFile ../home/plasma/sequoia/wallpaper.js
    ))
    (pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/new-ui-preview-top-panel.js" ''
      for (const panel of panels()) {
        if (!panel.widgets("org.kde.plasma.kickoff").length || !panel.widgets("org.kde.plasma.systemtray").length)
          continue;
        if (panel.location === "bottom") panel.location = "top";
        // KWin chooses the closest task delegate as its minimize target.
        if (panel.location === "top") {
          for (const task of panel.widgets("org.kde.plasma.icontasks")) task.remove();
        }
      }
    '')
  ];
  environment.etc."xdg/kwinrc".text = ''
    [Plugins]
    magiclampEnabled=true
    squashEnabled=false
  '';
  environment.etc."xdg/kdeglobals".source = pkgs.runCommand "preview-kdeglobals" { } ''
    cat ${pkgs.kdePackages.breeze}/share/color-schemes/BreezeDark.colors > "$out"
    cat >> "$out" <<'EOF'
    [Icons]
    Theme=WhiteSur-dark
    EOF
  '';
  environment.etc."xdg/sequoia-reference".source = import ../home/plasma/sequoia { inherit pkgs; };
  environment.etc."xdg/quickshell/new-ui".source =
    pkgs.runCommand "new-ui-quickshell" { nativeBuildInputs = [ pkgs.qt6.qtshadertools ]; }
      ''
        mkdir -p "$out"
        cp ${../home/plasma/quickshell}/*.qml "$out/"
        for shader in ${../home/plasma/quickshell}/*.frag; do
          qsb --qt6 -o "$out/$(basename "$shader").qsb" "$shader"
        done
      '';
  systemd.user.services.new-ui-dock = {
    description = "Shared Quickshell dock";
    # KDE resolves launchers with TryExec against the graphical session's PATH.
    enableDefaultPath = false;
    environment.NEW_UI_PREVIEW_DISPLAY = "${pkgs.writeShellScript "sequoia-display" ''
      exec ${pkgs.python3}/bin/python3 ${./preview-display.py} "$@"
    ''}";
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
