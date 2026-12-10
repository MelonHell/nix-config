{
  discord,
  makeWrapper,
  symlinkJoin,
}:

symlinkJoin {
  inherit (discord) pname version meta;
  paths = [ discord ];
  nativeBuildInputs = [ makeWrapper ];

  # The short PulseAudio buffer can starve voice playback under load.
  postBuild = ''
    rm "$out/bin/Discord" "$out/bin/discord"
    makeWrapper ${discord}/bin/Discord "$out/bin/Discord" --set PULSE_LATENCY_MSEC 100
    ln -s Discord "$out/bin/discord"
  '';
}
