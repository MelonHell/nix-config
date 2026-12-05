{
  kdePackages,
  lib,
  replaceDirectDependencies,
}:

let
  placesKio = kdePackages.kio.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./kio-places.patch ];
  });
  dolphin = kdePackages.dolphin.overrideAttrs (old: {
    pname = "sequoia-dolphin";
    patches = (old.patches or [ ]) ++ [ ./dolphin-places.patch ];

    propagatedBuildInputs = map (
      package: if package == kdePackages.kio then placesKio else package
    ) old.propagatedBuildInputs;
    cmakeFlags = old.cmakeFlags ++ [ "-DKF6KIO_DIR=${lib.getDev placesKio}/lib/cmake/KF6KIO" ];
  });
in
# Transitive dependencies also put stock KIO on Dolphin's runtime search path.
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
