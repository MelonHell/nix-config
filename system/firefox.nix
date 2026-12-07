{ config, ... }:

{
  programs.firefox = {
    enable = true;
    nativeMessagingHosts.packages = [
      config.home-manager.users.melonhell.programs.keepassxc.package
    ];
    policies.ExtensionSettings."keepassxc-browser@keepassxc.org" = {
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/keepassxc-browser/latest.xpi";
      installation_mode = "normal_installed";
    };
    preferences = {
      "widget.gtk.global-menu.enabled" = true;
      "widget.gtk.global-menu.wayland.enabled" = true;
    };
  };
}
