# Исправления по аудиту

Аудит конфига и оболочки Sequoia, затем исправления по группам. Каждая группа прошла ревью, `nix flake check` и сборку `nixosConfigurations.home-pc`. Видимые изменения проверены снимками из превью-ВМ без экрана (`nix run .#plasma-preview-shot`). Систему не переключали. Работа на паузе по просьбе владельца, остаток — в конце.

## Сделано

| Коммит | Что |
| --- | --- |
| a85954a, bbe09d3 | Раскладка по слоям: `hosts/home-pc/` (хост, железо, путь nh, квантум PipeWire), общие `system/` и `home/`, overlay `packages/` и `packages.x86_64-linux` во flake. `system/` больше не пишет в `home-manager.users.*`. `appearance.nix` вычисляется один раз. AGENTS.md обновлён. Замыкание системы не изменилось. |
| 4acf31d | Настройки KDE — один набор ключей для `/etc/xdg` и Home Manager. Тема для GTK4/libadwaita (`gtk-4.0/gtk.css`). Закреплён исходник WhiteSur. Удалены мёртвые ключи `kwinrc [DesktopSwitcher]/[WindowSwitcher]`. Правило окна ChatGPT перенесено в хост. Опция `sequoia.apps.telegram.enable`, тема Telegram без Pillow. Включены `nh clean`, `auto-optimise-store`, кэш numtide для llm-agents, btrfs autoScrub. Убран Qt5 Kvantum (Qt5-приложений нет). Снято предупреждение о версиях HM и nixpkgs. |
| 54121b4 | `plasma-preview-shot`: ВМ без окна, снимки обоих экранов через QMP, команды внутри сеанса. |
| 0c6a51f, 6c6892c | Док: файл можно перетащить на скрытый док; после меню фокус возвращается окну, но только на текущем рабочем столе; колесо накапливает дельты; подпрыгивание доигрывает до конца; попапы не отъезжают от плитки; «открепить всё» сохраняется (`launchersSaved`); карточки превью и стопки размыты; док и панель строятся только на подключённых экранах. |
| 682767c | Собственные превью дока больше не зажигают индикатор захвата экрана; свёрнутые плитки держат поток, только пока док виден; иконка подпрыгивает до появления окна; меню и превью создаются при первом использовании; исправления в `appmenu.py`, `indicators.py` и `ApplicationMenu`; абсолютные пути `ktrash6` и `kioclient`. |
| 45778d5, b6d4752 | Уведомления: играют звуки; правила «Не беспокоить», срочности и полноэкранного режима как в Plasma; после выхода из DND нет баннеров-призраков; критичные баннеры на слое Overlay, остальные не перекрывают попапы; клик открывает окно приложения и не запускает закреплённое. `PopupFocus` стал общим синглтоном, фокус возвращается после всех попапов панели. Spotlight: Esc учитывает ввод через IME, первый элемент выбран, работают Home/End/PgUp/PgDn. |
| c440497 | Пункт управления: строки Wi-Fi и Bluetooth не пересоздаются на каждый тик сигнала; Esc в поле пароля отменяет ввод; кнопки плеера нарисованы глифами вместо символов; колесо громкости накапливает дельты; яркость с троттлингом; дата в календаре с заглавной буквы; формат времени по локали; аватарки в уведомлениях; подписи индикаторов переведены. |
| a769d7d, 0b4eddc | «Не усыплять» — через `InhibitionControl` Plasma, `keep-awake.py` удалён. Блокировка, выход, перезагрузка и выключение — через `SessionManagement`, в меню добавлен «Сон». Помощники перезапускаются с растущей задержкой до 30 с и пишут причину в журнал. `removable-devices`: без лишних обновлений, ошибки видны в интерфейсе. Spotlight: поиск с другой раскладкой (ru↔en), короткие запросы не забивают выдачу. |
| bc00d98 | Юнит оболочки: `qs` запускается без bash, с перезапуском без лимита, `restartTriggers` и выключенным file watcher; синхронизация для горячей перезагрузки — отдельный юнит только в превью-ВМ. Meta назначается отдельным oneshot-юнитом с повтором. Добавлена опция `sequoia.enable`. |

## Не сделано и почему

- **D1.1, фокус клавиатуры у дока.** Предложенный аудитом `WlrKeyboardFocus.None` ломает меню дока: KWin не даёт grab. Оставлен `OnDemand`, а фокус после меню возвращается прежнему окну.
- **B5, B11, B18, B21.**
  - B5 — сводка при выходе из DND и заглушение звука на время DND не сделаны. Звук в DND просто не играет.
  - B11 — баннер с набранным ответом при открытии центра уведомлений по-прежнему гасится: центр занимает то же место, что баннеры.
  - B18 — новое сочетание для фокуса на панель. Это новая функция; решать владельцу.
  - B21 — Spotlight на двух мониторах. Нужна живая проверка: в ВМ нельзя кликнуть по второму экрану.
- **B53, фильтр виртуальных аудиовыходов.** null-sink и выходы EasyEffects неотличимы по свойствам узла. Решать владельцу.
- **B34 оказалась ложной находкой.** Индикатор питания используют экраны блокировки и входа.
- **Правило chatgpt-shadow.** Отчёт A3b утверждал, что правило не работало; это неверно, KWin 6.8 читает группы правил из `/etc/xdg` и без списка. Перенос в хост всё равно корректен.
- **Вне репозитория или требует решения владельца:**
  - корень щелчков PipeWire — нужно железо;
  - RTC Windows в UTC и подтома btrfs;
  - PR в KDE-Rounded-Corners;
  - отказ от патча KIO и Dolphin;
  - ограничения `happd`;
  - приватный kicker в Spotlight — публичная замена означает переписать поиск;
  - замер `QSG_RENDER_LOOP`.
- **`sequoia.enable = false`.** Хост пока не собирается: `home/keepassxc.nix` пишет `programs.plasma.configFile`. Правка есть в незаконченной A4b.

## Проверить вживую
- Перетащить файл из Dolphin на плитку, папку и корзину при скрытом доке.
- Восстановление фокуса после меню дока на двух мониторах.
- Освобождается ли поток свёрнутых плиток, когда док спрятан.
- Попап громкости: в ВМ не открывался ни до, ни после правок.
- `PopupFocus` с попапами на двух мониторах.
- Переключение слоя баннера на критичный на лету.
- Подпрыгивание при запуске приложения.
- Тень ChatGPT (`wmclass chatgpt`).
- Meta после входа на железе.
- Задержка `qs ipc` по Meta: в ВМ 95–400 мс.

## Слияние с изменениями автора

Изменения автора (9 коммитов `origin/master`: хост `home-pc`, автозапуск, своя GTK-тема на CSS, генерация Kvantum и палитры KDE, `RecursiveMenu`, `SystemState`, проверка `wayland-integration`) слиты с нашими правками обычным merge-коммитом «Merge the author's audit fixes and the home-pc rename». При конфликте за основу взяты наши правки, новое у автора сохранено.

Спорное:

- **«Не усыплять».** Оставлен `InhibitionControl`, `keep-awake.py` удалён; в `AUDIT.md` автора сказано «сохранить помощник» — это не принято.
- **`PopupFocus`.** Общий синглтон в `services`. `StatusPopupController` автора оставлен только для учёта открытых попапов панели (`held`, ширина, края), фокус окна ведёт синглтон.
- **Фокус клавиатуры панели.** Нет автозахвата `|| !autoHide.hidden` из правки автора: `OnDemand` только для меню приложения и попапов.
- **Подписи `StatusIndicators`.** Свойства `layoutAccessibleName` и `batteryAccessibleName` (имена автора); значения без `qsTr` приходят от хоста: панель и экран входа берут их из каталогов и KI18n. Ключ `keyboardLayoutName` удалён как дубль.
- **`ServiceProcess`, уведомления, `CaptureActivity`.** Наши backoff до 30 с и правила уведомлений; фильтр собственного процесса перенесён в `CaptureGraph.mjs`. Добавлена реакция на скачок часов (`SystemState`) в окончании «часа тишины».
- **Один экземпляр настроек.** SSH, `hardwareClockInLocalTime` и ChatGPT-тень — в хосте (тень как правило окна Plasma, не `/etc/xdg/kwinrulesrc`). Sunbird — в `home/sunbird.nix` из overlay. `home.stateVersion` — в `hosts/home-pc/home.nix`. Данные оформления вычисляются в `desktop/theme.nix`, опция `sequoia.enable` объявлена в `desktop/options.nix`.
- **Spotlight-шорткат.** Остался наш ожидающий oneshot-юнит с повтором; от автора — одноразовый маркер миграции и проверка чужого назначения Meta.
- **Прокрутка попапов.** `ScrollingPopover` теперь строится на `ShellScrollView` автора.

## Осталось

Отчёты аудита лежат в `docs/audit/`, номера находок ссылаются на них:

| Префикс | Отчёт |
| --- | --- |
| D | `dock.md` |
| B | `bar.md` |
| U | `uikit.md` |
| P | `patches.md` |
| R | `research.md` |

Группы идут строго по одной: `nix flake check` видит незакоммиченные файлы соседа. Каждая группа — один коммит, затем ревью. Видимые изменения проверяются снимками `nix run .#plasma-preview-shot`. На группу уходит 30–60 минут; всего около 6–8 часов.

### 1. A4b «patches-checks» — доделать ветку `wip/a4b-patches-checks` (a0516af)
Исполнителя остановили посреди работы: `flake check` и сборка не прогонялись, правки не просмотрены. Что осталось:
- влить ветку в `master` или перенести правки из неё;
- прогнать `nix fmt`, `nix flake check --no-update-lock-file` и сборку toplevel;
- проверить, что вывод темы SDDM совпадает побайтно с прежним `layout.patch` (сравнить деривации);
- проверить `nix eval` хоста при `sequoia.enable = false`;
- снять снимок экрана входа и экрана блокировки.

Состав группы:
- **Первым пунктом — сборка при `sequoia.enable = false`.** Сейчас хост не собирается: `home/keepassxc.nix` пишет `programs.plasma.configFile` (kwalletrc), а plasma-manager без модуля sequoia не подключён. При `true` поведение не должно измениться.
- **Замечания ревью A4a:**
  - `spotlight-shortcut.py` ждёт само действие plasmashell «activate application launcher», а не компонент plasmashell. Это действие регистрируется позже, и Plasma может успеть забрать Meta обратно.
  - Нужен общий таймаут: `TimeoutStartSec` у oneshot-юнита плюс таймауты на вызовы D-Bus.
  - В `desktopmenu.cpp:33-36` есть мёртвая ветка `XDG_RUNTIME_DIR/new-ui-shell`: эту ссылку больше никто не создаёт.
- **Замечания ревью A3b:**
  - `desktop/README.md:27,:46` — упомянуть `sequoia.apps.telegram.enable`;
  - у `sequoia-gtk` аргумент `whitesur-gtk-theme` нужен только для `meta` — убрать или обосновать.
- **Патчи (P §1.1, §1.5):** `patchFlags = [ "-p1" "-F0" ]` для всех своих патчей и `(old.patches or [ ])`.
- **SDDM (P §1.4):** `layout.patch` переписывает около 65% `Main.qml`, а хунки `VirtualKeyboard.qml` на новом апстриме уже не ложатся. Поэтому полные файлы форка хранятся в репозитории, а проверка в `checks` сверяет sha256 исходников из `plasma-desktop/share/sddm/themes/breeze`. При расхождении сборка красная с сообщением «пересмотрите форк». Экран блокировки остаётся патчем: там PAM и отпечаток, тянуть апстрим безопаснее.
- **Проверки в `desktop/checks`:**
  - `qmlcachegen` по пропатченным QML блокировки (`shells/org.kde.plasma.desktop/contents/lockscreen/*.qml`), по теме SDDM, по `session/*.qml`, `Splash.qml` и `modules/desktop/PlasmaMenu.qml`;
  - запрет `import Quickshell`/`qs.*` только в файлах, которые грузит plasmashell (`PlasmaMenu.qml` и используемые им типы `design/`). Запрет на весь kit — в B3b: сейчас `GlassSurface.qml`, `CapsuleButton.qml`, `BlurRegion.qml`, `ShellWindow.qml` и `Tooltip.qml` (через `Callout`) тянут Quickshell или `Sequoia.Material`, и полный запрет сразу упадёт.
- **Если хватит времени:** offscreen-загрузка QML блокировки и SDDM. Иначе — в B3b.

### 2. A4c «session-screens» (P §1.4–1.5)
- **`session/SessionBackdrop.qml:8`.** Картинка 3840×2160 (по заголовку IHDR; размер 6144×3456 в аудите ошибочен) декодируется синхронно в greeter и сплэше. Сделано: `asynchronous: true` и `sourceSize` по экрану × DPR, пока ширина неизвестна, источник не задаётся. Уменьшенная копия в сторе не нужна.
- **`sequoia-theme/default.nix:231`.** Находка ошибочна: файл обоев `3840x2160.png` действительно 3840×2160 (проверено по IHDR), имя честное. Переименование, сделанное в 68b01d3, откачено.
- **`session/SessionClock.qml:51,63`.** Формат зашит: время `"hh:mm"`, дата `"dddd, d MMMM"`. Брать время из `locale.timeFormat(Locale.ShortFormat)`, дату — из длинного формата локали без года.
- **Белый фон блокировки на втором мониторе.** Снимок `lock-2.png` из группы V; в журнале «Cannot use same item on different windows» и предупреждения `ShaderEffectSource`. Похоже, один Item переиспользуется в окнах двух экранов. Найти по `lockscreen.patch`, проверить снимком обоих экранов блокировки.
- **Клавиша Menu на рабочем столе.** В `folder-menus.patch` `FolderView.qml` вызывает `dir.openDesktopMenu(listener, Qt.point(0, 0))`, и меню открывается в левом верхнем углу. Открывать у центра выделения или у курсора.
- **Кэш `QQmlEngine` в `desktopmenu.cpp`.** Сейчас новый движок и перекомпиляция QML на каждый правый клик. Нужен один движок на процесс, `clearComponentCache()` — только в dev-режиме по переменной окружения.
- **`lockscreen.patch`, заглушки.** Невидимый `WallpaperFader` и пустой `Item` в `actionItems` — низкий приоритет. Убрать, если это не ломает раскладку `SessionManagementScreen`.

### 3. UI kit (U §1–5), четыре группы
Цель — одно место с элементами на общих правилах; модули только ссылаются на них. В аудите 22 вида дублирования (U §1, D1–D22) и литералы в `modules/` (U §2).

**Решение 4 — kit в два слоя:**
- **Ядро `Sequoia.Kit`:**
  - только QtQuick, Controls.Basic, Shapes и C++-плагин материала;
  - ставится Nix-деривацией в `lib/qt-6/qml`;
  - plasmashell, kscreenlocker и сплэш получают его через `environment.systemPackages`, SDDM — через `services.displayManager.sddm.extraPackages` (образец — `desktop/nixos/appearance.nix:65`).
- **Слой оболочки** (`GlassSurface`, `ShellWindow`, `TooltipHost` — всё, что импортирует Quickshell) остаётся `qs.design`.
- **Риск:** если ядро не загрузится, сломается экран блокировки и сеанс нельзя будет разблокировать. Поэтому в B3b обязательна проверка, которая грузит QML блокировки, SDDM, сплэша и `PlasmaMenu` offscreen (`QT_QPA_PLATFORM=offscreen`) с теми же путями импорта, плюс снимок блокировки из ВМ.

Группы:
- **B1 (U шаги 0–4).**
  - Ratchet-счётчик литералов в `check-shell-resources.py`. Сейчас литералов: радиусы — 15, `pixelSize` — 11, `duration`/`interval` — около 15, импорт Fusion — 3.
  - Семантические токены (`ui` в `Appearance.mjs`, роли в `Theme.qml`) поверх нынешних значений.
  - Только переносы файлов:
    - `StatusSymbol` → `Glyph`;
    - `LevelSlider` → `Slider`;
    - `StatusPopover` и Anchor → `Popover`;
    - `BarButtonBackground` и `ControlBackground` → `Highlight`;
    - `StatusButton` → `BarButton`;
    - `ConnectivityRow` → `ListRow`.
  - Spotlight перестаёт импортировать `qs.modules.statusbar` (B57).
  - `Label` и `SectionHeader` вместо 38 мест с `font.family`; заголовки в одном начертании (в Wi-Fi и Bluetooth Bold станет DemiBold).
  - Токены радиусов, анимации и задержек.
  - **Видно владельцу:** радиусы 6/9 → 7/8 меняются на 1 px.
- **B2 (U шаги 5–7).**
  - Контролы Button, Switch, TextField и ScrollView без Fusion (D19), `ConfirmDialog`.
  - `PopoverButton` вместо 7 копий кнопок и 8 ручных якорей; из `StatusBar.qml:57-96` уходят ручные `x`; `closePolicy` и Escape переезжают в `Popover`.
  - Меню:
    - `visible`/`height` внутри `MenuItem` вместо обхода из 11 строк;
    - `DynamicMenu` и `RadioMenu`;
    - `ExportedMenu`, `PlasmaMenu`, `KeyboardLayoutMenu` и `TaskMenu` на адаптерах.
  - Глифы «×» в `NotificationCard` (B29) и заряд в иконке батареи (B35).
  - Проверка — снимки Пункта управления, Wi-Fi, диалога корзины, меню приложения, меню рабочего стола (plasmashell проверять отдельно, у него другой движок) и меню дока.
- **B3a (U шаг 8 и деривация ядра).**
  - `Surface`, `Callout` и `BlurRegion`; `DockPopup`, `NotificationSurface`, `TaskMenu` и `Tooltip` на них.
  - Один контур блюра вместо трёх механизмов (`GlassSurface`, `PopupBlur`, `BackgroundEffect`).
  - Nix-деривация `Sequoia.Kit`.
- **B3b (U шаги 9–10).**
  - Сеанс, SDDM, блокировка, сплэш и plasmashell берут ядро kit. `SessionStyle`, `SessionMenu` и ручное копирование `StatusIndicators.qml`/`Appearance.mjs` в `sequoia-theme/default.nix:165-169` удаляются, `StatusIndicators` собирается из `Glyph`.
  - Уходит висячий симлинк `/etc/sequoia/session` из `plasma-desktop/default.nix:16`.
  - Offscreen-проверка загрузки (см. риск выше).
  - Закрепление: литералов ноль (ratchet = 0), запрет `QtQuick.Controls` в `modules/`, `qmllint` в `checks/default.nix`.

### 4. Архитектура оболочки, четыре группы
- **B4a — сделано.**
  - Разрезать `TaskService`: модель задач, закрепления и порядок, история, папки (D §6.1).
  - Одно правило для синглтонов: службы — синглтоны в `services/`, без копий на каждый экран.
  - Службы без i18n: тексты формирует UI.
  - Состояние уведомлений в UI (раскрытие, ответ) отделить от службы.
- **B4b — сделано.**
  - `modules/statusbar` → `bar/` (панель, меню приложения, экспортированные меню), `controlcenter/` (пункт управления, страницы, `ConnectivityHeader`) и `statusitems/` (трей, часы и календарь, захват, файловые операции, накопители, звук, `StatusPopupController`). Зависимости: `bar` → остальные, `statusitems` → `controlcenter` и `notifications`.
  - `SystemStatus` → `services/`; `NotificationReply` — отдельным компонентом.
  - «Язык» переехал из `DockSettingsMenu` в меню Apple панели (D6.3). **Видно владельцу.**
  - B27: контроллеры Wi-Fi и Bluetooth — это `NetworkStatus` и `BluetoothService` (перенос автора); общий `OperationTracker` (имя, код ошибки, лимит 30 с) и `ConnectivityHeader` добавлены. Нужен прогон на железе.
  - Замечания ревью B3b: `session-qml` краснеет на `TypeError`/`ReferenceError`; `session-roots` грузит `MainBlock` и SDDM `Main` (`LockScreenUi` вне `kscreenlocker_greet` не грузится); `check-kit-core.py` держит белый список импортов.
- **B4c — настройки (решение 7) — сделано.**
  - **Где хранятся:**
    - конфиг `~/.config/sequoia-shell/config.json`: язык, размер значков, режим видимости, увеличение, вид стопки;
    - состояние `~/.local/state/sequoia-shell/dock.json`: закрепления, порядок, история, папки, разделители;
    - значения перечислений — строками.
  - **Миграция:**
    - если JSON нет, читать `~/.config/quickshell/new-ui/{shell,dock}.ini` и переводить числовые значения в строки;
    - учесть `launchersSaved`: пустой список с флагом — это «всё откреплено», а не «нет настроек»;
    - писать с `atomicWrites`; ini не удалять, чтобы был откат.
  - **Разбор:** чистая функция в `.mjs` и node-тест в `flake checks` на фикстурах (0, 1 и 2 закрепления, все значения перечислений).
  - **Писатель один:** синглтон настроек. Доки и панели только читают его и шлют ему запросы.
  - **Требование AGENTS.md:** повторный вход и пересборка сохраняют список, порядок и количество. При `nhs` юнит оболочки перезапускается, поэтому миграция идемпотентна.
  - **Сделано:**
    - `settings/ShellPreferences.qml` — единственный писатель (`DockPreferences` удалён); окна и службы читают свойства и зовут `set*`. Все логические настройки дока и язык, контраст — в `config.json`, остальное — в `dock.json`; обе записи синхронные (`blockWrites`, `atomicWrites`), сразу при изменении.
    - Разбор ini — `settings/SettingsMigration.mjs`, проверка `check-settings-migration.mjs` на `fixtures/settings-migration.json` в `nix flake check`; `wayland-integration` кладёт старые ini и сверяет JSON после закрепления, перестановки, перезапуска и SIGKILL.
    - Замечания ревью B4a: `RecentApps` и `DockIndicators` создаются вместе с оболочкой; `tooltip.owner` в `TrayTooltip`; защита в `WindowThumbnail`.
- **B4d — переименование `new-ui` → `sequoia-shell` (решение 8, последней группой).**
  - Меняются: юнит, `/etc/xdg/quickshell/sequoia-shell`, namespace слоёв, ссылка IPC и плагины `NewUi.*` → `Sequoia.*`.
  - Миграция B4c читает старые пути.
  - Обновить `desktop/REFERENCES.md`, `desktop/README.md` и `AGENTS.md`.
  - **Видно владельцу:** старый каталог настроек больше не используется.

### 5. Мелкие хвосты
- D1.9: переключение стопки повторным кликом не воспроизвелось.
- D1.5: подпрыгивание до появления окна сделано в A1b; живьём не проверено.
- Замечания последних ревью, не блокеры:
  - **KeepAwake:** состояние своё у каждого процесса, с апплетом батареи Plasma не делится.
  - **Уведомления:** критичное уведомление, не показанное из-за лимита в три баннера, гасится при выходе из DND.
  - **Повтор oneshot для Meta:** путь повтора не гоняли.
  - **`canRaiseApplication`:** не пересчитывается, если окно сменилось, а их число осталось тем же.
- Вопросы владельцу:
  - B18 — сочетание клавиш для фокуса на панель;
  - B53 — фильтр виртуальных аудиовыходов;
  - PR в KDE-Rounded-Corners;
  - патч KIO/Dolphin (рекомендация — оставить).
