{ pkgs, ... }:

let
  desktopMenus = pkgs.callPackage ../packages/plasma-desktop { };
in
{
  imports = [
    ./preview-vm.nix
    ./preview-shell.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  networking.networkmanager.enable = true;
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;
  users.users.melonhell = {
    isNormalUser = true;
    initialHashedPassword = "$y$j9T$/8ejPTS4RC50qKT39jppR/$ng9Na4gaYX0KWtXWqx8IsSOcUBukLKYAvkLg.DHzmg/";
  };

  environment.etc."xdg/kscreenlockerrc".text = ''
    [Daemon]
    Autolock=false
    LockOnResume=false
  '';

  # KPackage looks up the whole desktop layout in a single directory.
  systemd.user.services.plasma-plasmashell = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false;
    serviceConfig.ExecStart = [
      ""
      (pkgs.writeShellScript "start-preview-plasmashell" ''
        export XDG_DATA_DIRS="${desktopMenus}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
        export QML2_IMPORT_PATH="${desktopMenus}/lib/qt-6/qml''${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
        exec ${pkgs.kdePackages.plasma-workspace}/bin/plasmashell --no-respawn
      '')
    ];
  };

  environment.systemPackages = [
    (pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; })
    (pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/new-ui-sequoia-wallpaper.js" (
      builtins.readFile ../home/plasma/sequoia/wallpaper.js
    ))
    (pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/new-ui-preview-quickshell-statusbar.js" ''
      for (const panel of panels()) {
        if (["bottom", "top"].includes(panel.location)
            && panel.widgets("org.kde.plasma.kickoff").length
            && panel.widgets("org.kde.plasma.systemtray").length)
          panel.remove();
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
  system.stateVersion = "26.11";
}
