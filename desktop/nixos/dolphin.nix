{
  config,
  lib,
  pkgs,
  sequoiaAppearance,
  ...
}:

let
  appearance = sequoiaAppearance;
  inherit (appearance.metrics) controlRadius dolphinPlaces type;
  inherit (appearance.scheme.palette)
    control
    selection
    state
    surface
    ;
in
{
  config = lib.mkIf config.sequoia.enable {
    environment.plasma6.excludePackages = [ pkgs.kdePackages.dolphin ];
    environment.systemPackages = [ (pkgs.callPackage ../packages/sequoia-dolphin { }) ];

    environment.etc."xdg/dolphinrc".text = lib.generators.toINI { } {
      PlacesPanel."IconSize[$i]" = dolphinPlaces.iconSize;
      SequoiaPlaces = lib.mapAttrs' (name: lib.nameValuePair "${name}[$i]") {
        LeadingInset = dolphinPlaces.leadingInset;
        IconTextGap = dolphinPlaces.iconTextGap;
        RowGap = dolphinPlaces.rowGap;
        BodyPixelSize = type.body;
        SectionPixelSize = type.caption;
        AccentColor = control.accent;
        ContentShadow = state.dolphinPlacesContentShadow;
        ContentShadowRadius = dolphinPlaces.contentShadowRadius;
        SidebarTint = surface.dolphinPlacesTint;
        SelectedBackground = selection.dolphinPlacesBackground;
        SelectionInset = dolphinPlaces.selectionInset;
        SelectionRadius = controlRadius;
      };
    };
  };
}
