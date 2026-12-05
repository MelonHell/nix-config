{ config, lib, ... }:

let
  configDir = "${config.xdg.configHome}/keepassxc";
  settingsFile = config.xdg.configFile."keepassxc/keepassxc.ini";
in
{
  xdg.autostart.enable = true;

  programs.keepassxc = {
    enable = true;
    autostart = true;
    settings = {
      General.ConfigVersion = 2;
      Browser = {
        Enabled = true;
        BestMatchOnly = true;
        AlwaysAllowAccess = true;
        AlwaysAllowUpdate = true;
        UpdateBinaryPath = false;
        Browser_AllowLocalhostWithPasskeys = true;
      };
      GUI = {
        AdvancedSettings = true;
        CheckForUpdates = false;
        ColorPasswords = true;
        CompactMode = true;
        MinimizeOnClose = true;
        MinimizeOnStartup = true;
        ShowTrayIcon = true;
      };
      Security = {
        LockDatabaseIdleSeconds = 3600;
        LockDatabaseScreenLock = false;
      };
      PasswordGenerator = {
        Length = 32;
        SpecialChars = false;
      };
    };
  };

  # Seed a writable INI on first use so KeePassXC can persist settings and browser associations.
  xdg.configFile."keepassxc/keepassxc.ini".enable = lib.mkForce false;

  home.activation.seedKeePassXCSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -e ${lib.escapeShellArg "${configDir}/keepassxc.ini"} ]]; then
      (
        umask 077
        run mkdir -p -- ${lib.escapeShellArg configDir}
        run cp --update=none --no-preserve=mode -- \
          ${lib.escapeShellArg settingsFile.source} \
          ${lib.escapeShellArg "${configDir}/keepassxc.ini"}
      )
    fi
  '';
}
