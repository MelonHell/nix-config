{
  discord-phoenix,
  fetchFromGitHub,
  lib,
  llvmPackages,
  makeWrapper,
  runCommand,
  rustPlatform,
}:

let
  version = "0.6.9";
  src = fetchFromGitHub {
    owner = "sunbird-tools";
    repo = "sunbird";
    rev = "cf53563922538caeeefd11da2dbd369544777afb";
    hash = "sha256-pjvyt/WKvKBd+QVpg8XZuOwMwxXbCNUOeK+47/y3AHg=";
  };
  sunhook = fetchFromGitHub {
    owner = "sunbird-tools";
    repo = "sunhook";
    rev = "00b86444ca620a3ace02d873099226223cf74e7b";
    hash = "sha256-L+jdNOxBJk/IEWLqXAP7F3DKBGcfYJKshP7riRJ/VrI=";
  };
  loader = rustPlatform.buildRustPackage {
    pname = "sunbird-loader";
    inherit version src;
    cargoHash = "sha256-96qwaB88DfLdsK2J3CsV0dlGWRa51uuUnP8H9eL1mXs=";
    patches = [
      ./sunbird-nix-launcher.patch
    ];
    nativeBuildInputs = [ llvmPackages.clang ];
    cargoBuildFlags = [
      "-p"
      "phoenix-loader"
    ];
    cargoTestFlags = [
      "-p"
      "phoenix-loader"
    ];
    env.CARGO_PROFILE_RELEASE_LTO = "thin";

    # Cargo vendors the sys crate without its sibling C sources.
    postPatch = ''
      ln -s ${sunhook}/shadowhook "$cargoDepsCopy/shadowhook"
    '';

    # Keep the loader's SQLite bundled as upstream does inside the AppImage.
    postConfigure = ''
      unset LIBSQLITE3_SYS_USE_PKG_CONFIG
    '';
  };
  phoenixWithLoader = discord-phoenix.overrideAttrs (old: {
    extraBwrapArgs = (old.extraBwrapArgs or [ ]) ++ [
      "--setenv LD_PRELOAD ${loader}/lib/libphoenix.so"
    ];
  });
in
runCommand "sunbird-${version}"
  {
    nativeBuildInputs = [ makeWrapper ];
    passthru = { inherit loader; };
    meta = {
      description = "Sunbird plugins for Discord Phoenix";
      homepage = "https://sunbird.tools/";
      license = lib.licenses.eupl12;
      mainProgram = "sunbird";
      platforms = discord-phoenix.meta.platforms;
    };
  }
  ''
    makeWrapper ${lib.getExe phoenixWithLoader} "$out/bin/sunbird" \
      --set SUNBIRD_NIX_LAUNCHER /run/current-system/sw/bin/sunbird

    mkdir -p "$out/share/applications"
    substitute ${discord-phoenix}/share/applications/com.discord.libdiscord.desktop \
      "$out/share/applications/sunbird.desktop" \
      --replace-fail 'Name=Discord Phoenix' 'Name=Sunbird' \
      --replace-fail 'Exec=discord-phoenix' 'Exec=sunbird'
  ''
