{
  kdePackages,
  replaceDirectDependencies,
}:

let
  placesKio = kdePackages.kio.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./kio-places.patch ];
  });
  dolphin = kdePackages.dolphin.overrideAttrs (old: {
    pname = "sequoia-dolphin";
    patches = (old.patches or [ ]) ++ [ ./dolphin-places.patch ];
  });
in
# The Places styling uses Qt widget properties and leaves KIO's ABI intact.
# Replace the runtime dependency so KIO styling changes can reuse the Dolphin build.
(replaceDirectDependencies {
  drv = dolphin;
  replacements = [
    {
      oldDependency = kdePackages.kio;
      newDependency = placesKio;
    }
  ];
}).overrideAttrs
  (_: {
    inherit (dolphin) meta;
  })
