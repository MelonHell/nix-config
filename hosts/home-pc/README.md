# Восстановление home-pc

С локальной консоли примени нужную конфигурацию через `run0 nixos-rebuild switch --flake /home/melonhell/config#home-pc`.

До проверки SSH с локальной консоли восстанови из доверенной копии домашнего каталога `~/.ssh/authorized_keys` с владельцем `melonhell` и правами `0600`. Для `~/.ssh` нужны права `0700`. SSH слушает порт `2222`.

Home Manager хранит прежние файлы автозапуска в `~/.local/state/home-manager/backups/`. Побайтные копии GPU Screen Recorder находятся в `~/.local/state/home-manager/gpu-screen-recorder/`. При восстановлении верни нужную копию под именем `~/.config/gpu-screen-recorder/config_ui` с правами `0600`.
