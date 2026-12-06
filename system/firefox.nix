{ pkgs, ... }:

{
  programs.firefox = {
    enable = true;
    nativeMessagingHosts.packages = [
      pkgs.keepassxc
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
