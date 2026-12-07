{
  electron_43,
  flac,
  libpulseaudio,
  vscode,
}:

let
  electron = electron_43.unwrapped.overrideAttrs (old: {
    # Electron PR #54629 by kethinov, backported by HBlanqueto for Electron 43.
    patches = (old.patches or [ ]) ++ [ ./electron-wayland-appmenu.patch ];
  });
in
vscode.overrideAttrs (old: {
  buildInputs = old.buildInputs ++ [
    flac
    libpulseaudio
  ];

  preInstall = (old.preInstall or "") + ''
    # Replace the bundled runtime and keep Microsoft's app and launch scripts.
    rm -rf code chrome* *.pak *.bin *.so *.so.* icudtl.dat locales vk_swiftshader_icd.json
    for asset in ${electron.dist}/*; do
      name="''${asset##*/}"
      if [ "$name" = resources ]; then
        continue
      fi
      cp -r "$asset" .
      if [ ! -L "$name" ]; then
        chmod -R u+w "$name"
      fi
    done
    mv electron code
  '';

  preFixup = (old.preFixup or "") + ''
    gappsWrapperArgs+=(--set CHROME_DEVEL_SANDBOX "$out/lib/vscode/chrome-sandbox")
  '';
})
