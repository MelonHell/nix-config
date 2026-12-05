# Оболочка Sequoia для NixOS

Модуль включает сеанс KDE Plasma, оболочку QuickShell, оформление окон и приложений, SDDM и экран блокировки. Если хост использует Home Manager как модуль NixOS, его пользователи также получают настройки Plasma и GTK через `home-manager.sharedModules`.

## Подключение

Добавьте экспорт этого flake в список `modules` своего `nixosSystem`. В примере вход с этим репозиторием называется `sequoia`.

```nix
modules = [
  inputs.sequoia.nixosModules.sequoia
  ./configuration.nix
];
```

Политика лицензий хоста должна разрешать пакет курсоров `apple_cursor`. Зависимости `plasma-manager` и `apple-fonts` передаёт экспортирующий flake. Если содержимое `desktop/` станет корнем отдельного flake, сохраните эти два входа и экспортируйте модуль из корня.

```nix
nixosModules.sequoia = import ./. { inherit (inputs) apple-fonts plasma-manager; };
```

## Где вносить изменения

- Палитра, шрифты и размеры общие для QuickShell и нативных тем. [Appearance.mjs](quickshell/design/Appearance.mjs)
- Окна, панели и сервисы оболочки находятся в [quickshell/](quickshell/), помощники D-Bus в [helpers/](helpers/).
- Исходники тем, плагины и патчи KDE лежат в [packages/](packages/). Их устанавливают [модули NixOS](nixos/), пользовательское оформление применяют [модули Home Manager](home/).
- Темы [Firefox](apps/firefox/) и [Telegram Desktop / AyuGram](apps/telegram/) берут цвета из той же палитры. Firefox использует их в тёмном режиме системной темы и во встроенной тёмной теме.

Тема Firefox ставит горизонтальные вкладки и кнопки окна в верхний ряд. Активная вкладка соединяется с панелью навигации, ниже идут закладки. У адресной строки скруглённая заливка без обводки. Ширину вкладок ограничивает Firefox, вертикальные вкладки используют штатную компоновку.

В AyuGram один раз откройте **Настройки → Настройки чатов → Фон чата → Выбрать файл**, укажите `/run/current-system/sw/share/themes/Sequoia.tdesktop-theme` и подтвердите применение. После обновления конфигурации клиент перечитает файл по этому пути при следующем запуске.

Для предпросмотра с горячей перезагрузкой запустите из корня этого репозитория `SHARED_DIR="$PWD/desktop" nix run .#plasma-preview`. [Референсы и работа с превью](REFERENCES.md) · [План оболочки](SHELL-ROADMAP.md)
