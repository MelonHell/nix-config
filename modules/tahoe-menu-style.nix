menuStyle:
menuStyle.overrideAttrs (old: {
  postPatch = (old.postPatch or "") + ''
    substituteInPlace menu_style.cpp \
      --replace-fail 'const auto config = QStandardPaths::writableLocation(QStandardPaths::ConfigLocation);' \
        'const auto config = QStandardPaths::locate(QStandardPaths::ConfigLocation, QStringLiteral("Kvantum/kvantum.kvconfig"));' \
      --replace-fail 'QSettings settings(config + "/Kvantum/kvantum.kvconfig", QSettings::IniFormat);' \
        'if (config.isEmpty()) return false;
        QSettings settings(config, QSettings::IniFormat);'
  '';
})
