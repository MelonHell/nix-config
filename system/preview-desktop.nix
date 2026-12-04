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
    script = ''
      packaged=/etc/xdg/quickshell/new-ui
      source_dir=/tmp/shared/quickshell
      if [[ ! -f "$source_dir/shell.qml" ]]; then
        exec ${pkgs.quickshell}/bin/qs -p "$packaged"
      fi

      live="$XDG_RUNTIME_DIR/new-ui-dock"
      export PATH="${pkgs.coreutils}/bin:$PATH"
      mkdir -p "$live"
      sync_sources() {
        local shader output stamp shaders_changed=false
        # Keep the guest inodes watched by Quickshell across successive saves.
        ${pkgs.rsync}/bin/rsync -rt --inplace --modify-window=-1 --delete --include='*.qml' --exclude='*' "$source_dir/" "$live/"
        for shader in "$source_dir"/*.frag; do
          [[ -f "$shader" ]] || continue
          output="$live/''${shader##*/}.qsb"
          stamp="$output.stamp"
          if [[ ! -e "$stamp" || "$shader" -nt "$stamp" || "$shader" -ot "$stamp" ]]; then
            touch -r "$shader" "$stamp"
            if ${pkgs.qt6.qtshadertools}/bin/qsb --qt6 -o "$output.tmp" "$shader"; then
              mv "$output.tmp" "$output"
              shaders_changed=true
            fi
          fi
        done
        # A fresh renderer picks up the new binaries even during a QML reload.
        if [[ $1 == watch && $shaders_changed == true ]]; then
          ${pkgs.systemd}/bin/systemctl --user --no-block restart new-ui-dock.service
        fi
      }
      # Host edits over virtiofs do not reliably generate guest inotify events.
      sync_sources initial
      (while sleep 0.4; do sync_sources watch; done) &
      exec ${pkgs.quickshell}/bin/qs -p "$live"
    '';
    serviceConfig = {
      Restart = "on-failure";
    };
  };

  system.stateVersion = "26.11";
}
