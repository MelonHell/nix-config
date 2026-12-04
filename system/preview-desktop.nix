{ pkgs, ... }:

{
  imports = [
    ./preview-vm.nix
    ./preview-shell.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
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

  environment.systemPackages = [
    (pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; })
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
  system.stateVersion = "26.11";
}
