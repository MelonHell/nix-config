{
  config,
  lib,
  pkgs,
  ...
}:

let
  configDir = "${config.xdg.configHome}/keepassxc";
  configPath = lib.escapeShellArg "${configDir}/keepassxc.ini";
  settingsFile = config.xdg.configFile."keepassxc/keepassxc.ini";
  secretServiceEnabled = lib.boolToString config.programs.keepassxc.settings.FdoSecrets.Enabled;
  sshAgentEnabled = lib.boolToString config.programs.keepassxc.settings.SSHAgent.Enabled;
in
{
  xdg.autostart.enable = true;
  systemd.user.sessionVariables.SSH_AUTH_SOCK = "\${XDG_RUNTIME_DIR}/ssh-agent";

  programs.keepassxc = {
    enable = true;
    autostart = true;
    settings = {
      General.ConfigVersion = 2;
      FdoSecrets.Enabled = true;
      SSHAgent.Enabled = true;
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

  xdg.dataFile."dbus-1/services/org.freedesktop.secrets.service".text = ''
    [D-BUS Service]
    Name=org.freedesktop.secrets
    Exec=${lib.getExe config.programs.keepassxc.package}
  '';

  programs.plasma.configFile.kwalletrc = {
    Wallet.Enabled = false;
    "org.freedesktop.secrets".apiEnabled = false;
  };

  # Seed a writable INI on first use so KeePassXC can persist settings and browser associations.
  xdg.configFile."keepassxc/keepassxc.ini".enable = lib.mkForce false;

  home.activation.seedKeePassXCSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -e ${configPath} ]]; then
      (
        umask 077
        run mkdir -p -- ${lib.escapeShellArg configDir}
        run cp --update=none --no-preserve=mode -- \
          ${lib.escapeShellArg settingsFile.source} \
          ${configPath}
      )
    fi
    run ${lib.getExe pkgs.crudini} --set ${configPath} FdoSecrets Enabled ${secretServiceEnabled}
    run ${lib.getExe pkgs.crudini} --set ${configPath} SSHAgent Enabled ${sshAgentEnabled}
  '';
}
