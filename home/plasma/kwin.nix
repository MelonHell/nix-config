{ inputs, lib, ... }:

let
  presets = lib.importJSON "${inputs.mac-tahoe}/src/offline/kwin-effects/acrylic-glass/src/presets.json";
  classic = lib.findFirst (
    preset: preset.choice == "classic"
  ) (throw "Missing Tahoe Classic preset") presets;
  components = classic.components // {
    panel = classic.components.panel // {
      BlurStrength = 14;
      Brightness = 0.66;
      Saturation = 1.08;
      MagnifyGlassStrength = 0;
      RgbDriftStrength = 0;
    };
  };
  materials = {
    general = classic.values;
  }
  // lib.mapAttrs (_: overrides: classic.values // overrides) components;
in
{
  xdg.dataFile = {
    "kwin/scripts/tahoe-maximized-panel/metadata.json".source = ./tahoe-maximized-panel/metadata.json;
    "kwin/scripts/tahoe-maximized-panel/contents/code/main.js".text = ''
      const panelLayout = ${builtins.toJSON (builtins.readFile ./panels.js)};
      ${builtins.readFile ./tahoe-maximized-panel/contents/code/main.js}
    '';
  };
  programs.plasma = {
    kwin = {
      borderlessMaximizedWindows = false;
      titlebarButtons = {
        left = [ ];
        right = [
          "minimize"
          "maximize"
          "close"
        ];
      };
    };
    window-rules = [
      {
        # The Wayland app ID "orca" also matches the screen reader's desktop file.
        description = "Orca IDE desktop file";
        match.window-class = "orca-ide orca";
        apply.desktopfile = {
          value = "orca-ide";
          apply = "force";
        };
      }
    ];
    configFile.kwinrc = {
      "org.kde.kdecoration2".BorderSize = "Tiny";
      DesktopSwitcher.LayoutName = "org.kde.breeze.desktop";
      WindowSwitcher.LayoutName = "org.kde.breeze.desktop";
      Plugins = {
        blurEnabled = false;
        liquidglassEnabled = true;
        mttkde_controlcenter_transitionEnabled = true;
        kwin4_effect_shapecornersEnabled = true;
        tahoe-maximized-panelEnabled = true;
        mttkde-dock-follows-screenEnabled = false;
        mttkde_dock_flushEnabled = false;
      };
      Effect-liquidglass = classic.values // {
        MaterialPreset = classic.value;
        BackingTint = classic.variant;
        ComponentMaterials = builtins.toJSON materials;
        WindowCornerRadius = 22;
        DockCornerRadius = 20;
        PopupCornerRadius = 6;
      };
      Effect-overview.BorderActivate = 9;
      Round-Corners = {
        Size = 28;
        InactiveCornerRadius = 28;
        OutlineThickness = 0;
        InactiveOutlineThickness = 0;
        SecondOutlineThickness = 0;
        InactiveSecondOutlineThickness = 0;
      };
    };
  };
}
