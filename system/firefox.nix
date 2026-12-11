let
  bitwardenId = "{446900e4-71c2-419f-a6a7-df9c091e268b}";
in
{
  programs.firefox = {
    enable = true;
    policies = {
      ExtensionSettings = {
        ${bitwardenId} = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/bitwarden-password-manager/latest.xpi";
          installation_mode = "normal_installed";
        };
        "keepassxc-browser@keepassxc.org".installation_mode = "blocked";
      };
      "3rdparty".Extensions.${bitwardenId}.environment.base = "https://vault.melonhell.ru";
      OfferToSaveLogins = false;
    };
    preferences = {
      "signon.autofillForms" = false;
      "widget.gtk.global-menu.enabled" = true;
      "widget.gtk.global-menu.wayland.enabled" = true;
    };
  };
}
