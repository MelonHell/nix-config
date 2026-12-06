# Аудит оболочки Sequoia: архитектура и сравнение с аналогами (порция «research»)

Проверено по исходникам: Quickshell 0.3.2 (/nix/store/j6as2wc8iz49k22hwgiijpxrf2in2q40-source), KWin 6.8.3, plasma-workspace 6.8.3,
plasma-desktop 6.8.3, powerdevil 6.8.3, kwindowsystem 6.32.0, plasma-manager (из flake.lock); аналоги склонированы и прочитаны:
NextKde, Aurora, thelerp/mac, MacShell, caelestia, end-4/dots-hyprland, DankMaterialShell, noctalia, macos-tahoe-liquid-kde.
Пометка «предположение» = по коду не доказано, указано чем проверить. Остальное сверено с кодом.

## 0. Установленные факты (на них опираются находки)

1. KWin 6.8.3 НЕ реализует wlr-foreign-toplevel и ext-foreign-toplevel; ext-image-capture тоже нет (src/wayland_server.cpp, src/wayland/*).
   Значит Quickshell.Wayland ToplevelManager и ScreencopyView на KWin пусты (Aurora README пишет то же). Окна даёт только libtaskmanager.
2. KWin 6.8.3 ограничивает org_kde_plasma_window_management и zkde_screencast только для sandbox-клиентов (wayland_server.cpp:132-166),
   поэтому libtaskmanager и ScreencastingRequest работают в процессе Quickshell без desktop-файла X-KDE-Wayland-Interfaces.
3. KWin 6.8.3 поддерживает ext-background-effect-v1 (src/wayland/backgroundeffect_v1.cpp, blur.cpp:166). Quickshell BackgroundEffect.blurRegion
   работает для любого окна-ProxyWindowBase (в т.ч. PopupWindow), Region поддерживает radius и пер-угловые радиусы. KWindowEffects 6.32 тоже ходит через ext-background-effect.
4. GlobalShortcut в Quickshell 0.3.2 есть только в Quickshell.Hyprland (hyprland_global_shortcuts_v1). На KWin не работает.
5. DBusMenuHandle в Quickshell QML_UNCREATABLE (src/dbus/dbusmenu/dbusmenu.hpp:122): глобальное меню из service+path средствами Quickshell получить нельзя
   (апстрим-PR #484 «expose DbusMenu to QML» не влит).
6. В plasma-workspace 6.8.3 appmenu и devicenotifier — внутренности апплет-плагинов (plasma_add_applet, нет qmldir в lib/qt-6/qml): импортировать нельзя.
   Smart launcher (Unity LauncherEntry) тоже внутри апплета taskmanager. Заменить ими python-помощники нельзя.
7. libnotificationmanager (server_p.cpp:93-110, jobsmodel_p.cpp:121-165): имена org.freedesktop.Notifications, org.kde.JobViewServer, org.kde.kuiserver
   Quickshell получает как НЕ-master: DontQueueService + AllowReplacement. Master = процесс с qApp-property _plasma_dbus_master (только plasmashell, shell/main.cpp:187).
8. plasma-workspace ставит D-Bus activation org.kde.plasma.Notifications.service -> plasma_waitforname: ранние уведомления ждут, пока Quickshell займёт имя. Это работает «из коробки».
9. В plasma-workspace есть публично устанавливаемый модуль org.kde.plasma.workspace.dbus (SessionBus/SystemBus.asyncCall, SignalWatcher, ServiceWatcher, Properties):
   D-Bus прямо из QML без python. SignalWatcher не отдаёт sender сигнала (dbussignalwatcher.cpp:onReceivedSignal).
10. В powerdevil ставится org.kde.plasma.private.batterymonitor с InhibitionControl (inhibit/uninhibit/isManuallyInhibited — штатный «Не усыплять» Plasma)
    и PowerProfilesControl; в plasma-workspace — org.kde.plasma.private.sessions (SessionManagement: lock/logout/shutdown/suspend/hibernate + can*).
11. Ни у одного аналога Quickshell не заменяет plasmashell: NextKde и Aurora держат plasmashell как хост обоев; NextKde подменяет ShellPackage (org.kos.desktop) на «голый»
    org.kde.desktopcontainment и рисует файлы рабочего стола сам (shell/desktop/modules/deskcenter, DesktopFilesService.qml).

## 1. Службы и помощники: как получают данные и что лучше

| Служба | Источник сейчас | Штатная альтернатива (проверено) | Вердикт |
|---|---|---|---|
| AudioService | Quickshell.Services.Pipewire | то же | оставить, образцово |
| NetworkStatus | Quickshell.Networking (NM) | org.kde.plasma.networkmanagement (plasma-nm, приватный, тяжёлый) | оставить; сложные случаи уходят в KCM |
| BluetoothPage/SystemStatus | Quickshell.Bluetooth, UPower, Mpris | org.kde.bluezqt | оставить; pairing-агента в Quickshell нет, ссылка на KCM верна |
| TaskService | org.kde.taskmanager (libtaskmanager) | у аналогов: ps+KWin-скрипт (Aurora), свой C++-демон+KWin-bridge (NextKde) | лучшее из доступного: тот же стек, что у Plasma Task Manager (группы, активности, рабочие столы, цель minimize) |
| WindowThumbnail | ScreencastingRequest + PipeWireSourceItem | ScreencopyView недоступен (факт 1) | оставить |
| NotificationService, FileOperations | org.kde.notificationmanager | Quickshell.Services.Notifications: нет истории, DnD, inhibition, KIO-задач, notifyrc | KDE-вариант оправдан; риски — п. 3.1 |
| FolderContents/DockFolders | org.kde.private.desktopcontainment.folder (из ПАТЧЕННОГО plasma-desktop) | Qt.labs.folderlistmodel: нет trash:/ и превью | оставить, но это приватный UI-ориентированный API (п. 3.2) |
| SpotlightRunner | org.kde.plasma.private.kicker RunnerModel | Milou (не в 6.8), D-Bus org.kde.krunner1 | оставить (тот же API у Kickoff) |
| CaptureActivity | pw-dump --monitor + разбор JSON (168 строк эвристик) | Pipewire.links/linkGroups + PwNode.properties (нужен PwObjectTracker) | допустимо; см. п. 2.4 |
| KeepAwake | python dbus-next (100 строк) + QML (53) | InhibitionControl из batterymonitor (факт 10) | ЗАМЕНИТЬ, п. 2.1 |
| indicators.py (Unity badges) | python dbus-next, сигнал Update | SignalWatcher без sender (факт 9), апплетный SmartLauncher недоступен (факт 6) | оставить по смыслу, объединить/переписать, п. 2.3 |
| ApplicationMenu/appmenu.py | python dbus-next + dbusmenu | DBusMenuHandle не создаётся (факт 5); AppMenuModel внутри апплета (факт 6) | оставить до PR #484, п. 2.5 |
| RemovableDevices/removable-devices.py | python dbus-next + UDisks2 (325 строк) | devicenotifier внутри апплета (факт 6); Quickshell UDisks нет | оставить; единственный честный путь — свой C++ (Solid/UDisks) |
| Выход из сеанса / блокировка | busctl через Quickshell.execDetached | org.kde.plasma.private.sessions SessionManagement | ЗАМЕНИТЬ, п. 2.2 |
| Meta -> Spotlight | python kglobalaccel + .desktop + qs ipc | plasma-manager hotkeys.commands (факт, см. п. 4.3) | ЗАМЕНИТЬ, п. 4.3 |

Помощников всего 4 python-процесса (appmenu, removable-devices, indicators — резидентные; keep-awake — по запросу) + pw-dump.
Измерено: голый импорт asyncio+dbus_next даёт ~24 МБ maxRSS на процесс, то есть ~72 МБ резидентно под три функции, которые выполняют по паре D-Bus-вызовов.

## 2. Находки по службам и помощникам

2.1 services/KeepAwake.qml, helpers/keep-awake.py, nixos/quickshell.nix:31 — архитектура/неоптимально — средняя.
  Отдельный python-процесс держит два fdo-ингибитора с таймаутами и логикой «потерян владелец». Plasma для той же функции («Вручную блокировать сон и блокировку экрана»)
  использует InhibitionControl { inhibit(reason), uninhibit(), isManuallyInhibited } из org.kde.plasma.private.batterymonitor (powerdevil, applets/batterymonitor/plugin/inhibitioncontrol.cpp:213-220).
  Сценарий: включить «Не усыплять» в Пункте управления, затем открыть апплет батареи Plasma/PowerDevil — состояние там не совпадёт (два независимых механизма).
  Исправить: заменить KeepAwake.qml на singleton с InhibitionControl (~10 строк), удалить keep-awake.py и shellHelper из quickshell.nix. Состояние и ошибки (isManuallyInhibitedError) даёт сам плагин.
  Бонус: тот же модуль даёт PowerProfilesControl (профиль питания из SHELL-ROADMAP, пункт 4); Quickshell.Services.UPower тоже имеет PowerProfiles.

2.2 modules/statusbar/ApplicationBar.qml:108-110, 119-122 — костыль — низкая.
  Блокировка, выход, перезагрузка, выключение — Quickshell.execDetached(["busctl","--user","call",...]). Нет проверки доступности (can*), нет Sleep/Switch User (в меню macOS есть «Сон»),
  зависимость от busctl в PATH юнита (enableDefaultPath=false, см. п. 4.4). Исправить: SessionManagement из org.kde.plasma.private.sessions (requestLogoutPrompt, requestShutdown, lock, suspend, can*).

2.3 helpers/indicators.py, services/TaskService.qml:222-229 — неоптимально — низкая.
  Резидентный python ради одного сигнала com.canonical.Unity.LauncherEntry.Update и отслеживания NameOwnerChanged (чистка записей умерших отправителей).
  SignalWatcher из org.kde.plasma.workspace.dbus заменить нельзя без потери очистки (sender не отдаётся). Варианты: (а) добавить QObject-синглтон в уже собираемый плагин
  NewUi.Launcher (там уже слинкован Qt6::DBus) — без python, без JSON-протокола; (б) если python остаётся — слить appmenu/indicators/removable в один процесс (экономия ~48 МБ).
  JSON.parse(line) в TaskService.qml:227 без try/catch: одна битая строка бросает исключение в обработчике.

2.4 services/CaptureActivity.qml:143-167 — неоптимально — низкая.
  pw-dump --monitor с разбором батчей по splitMarker "\n]\n" и 100+ строками эвристик (device.api, port.monitor, wrapped-бинарники). Любое изменение формата pw-dump ломает разбор молча
  (catch -> monitor.running=false -> рестарт через 2 с, без счётчика). Вариант: Pipewire.links + PwObjectTracker по нодам и PwNode.properties; но Quickshell не отдаёт порты/устройства/клиентов,
  поэтому часть эвристик (port.monitor, client.id -> application.process.binary) придётся брать из props самих нод — предположение, проверить: pw-cli i <id> для камеры и kwin-screencast-* показывает application.process.binary/device.api в props ноды.
  Пока не проверено — оставить, но добавить тест на записанной фикстуре pw-dump (сейчас тестов на разбор нет).

2.5 helpers/appmenu.py:88 — костыль — средняя.
  request_name("org.kde.kappmenuview") — имитация «виду меню», чтобы kded appmenu публиковал Wayland-registrar. Результат request_name не проверяется; если появится второй владелец
  (апплет appmenu в plasmashell после восстановления appletsrc), поведение неопределено. До PR #484 других вариантов нет; зафиксировать зависимость комментарием и проверкой результата.
  Плюсы текущего решения: версионирование (version в каждом сообщении) отсекает устаревшие ответы — это правильно.

2.6 services/ServiceProcess.qml:9-13 — неоптимально — низкая.
  Бесконечный перезапуск каждые 2 с без backoff и без лога: если помощник не стартует (нет в PATH, падение импорта), журнал и CPU будят каждые 2 с. Добавить счётчик/экспоненту и warn один раз.

2.7 services/NotificationService.qml:9-10, modules/notifications/NotificationCenter.qml:29-41 — архитектура — низкая.
  В «службе» живёт UI-состояние (activeCenter, centerScreen) и им управляют окна — скрытая глобальная мутация; PopupFocus.qml:30 читает его из синглтона, получая при этом taskService свойством.
  Вынести activeCenter/screen в отдельный UI-синглтон (NotificationUi) или в Shell-уровень.

2.8 services/NetworkStatus.qml:6,18-19; AudioService.qml:17; FolderContents.qml:3,9 — архитектура — низкая.
  Службы импортируют qs.i18n и отдают локализованные строки (networkName, soundOutputName, title). Служба должна отдавать данные, перевод — в модуле. Мелочь, но ломает «службы без UI-зависимостей» и мешает тестам со стабами.

2.9 services/TaskService.qml:19, modules/statusbar/PopupFocus.qml:18,28 — костыль/мёртвый код — низкая/средняя.
  ToplevelManager.activeToplevel на KWin всегда null (факт 1): ветка fallback в TaskService.activeScreen и вся проверка toplevel/previousToplevel в PopupFocus никогда не срабатывают, но создают видимость второго источника правды.
  Исправить: удалить импорт Quickshell.Wayland из этих файлов (останется WlrLayershell в окнах), оставить только tasks.activeTask.

2.10 services/qmldir:3-14, shell.qml:22-25 — архитектура — низкая/средняя.
  Смесь singleton-служб (Audio, Network, Notification, ...) и экземпляров с «протаскиванием» через свойства (TaskService -> ApplicationMenu, NotificationPopups, Spotlight, DockWindow; DockPreferences -> TaskService, DockFolders, DockWindow).
  Единого правила нет: PopupFocus берёт taskService свойством и NotificationService синглтоном. DockPreferences можно сделать синглтоном (как ShellPreferences) — тогда TaskService/DockFolders тоже синглтоны,
  из shell.qml уходит 5 свойств, а тестовые стабы подменяются через qmldir.

2.11 modules/statusbar/StatusBar.qml:62-104 + StatusPopoverAnchor.qml:8-10 — костыль — средняя.
  Восемь «якорей» со вручную просуммированными x (indicators.x + fixedIndicators.x + systemIndicators.x + button.x) ради Controls.Popup{popupType: Window}, которому Qt Wayland ставит верх по родителю.
  Первоклассный путь — Quickshell PopupWindow {anchor.item/rect/edges/gravity/adjustment} (так сделан DockPopup.qml:9-13): без якорей и без ручных координат, с BackgroundEffect.
  Цена: Controls.Popup даёт closePolicy/фокус/Escape — их придётся взять из PopupWindow.grabFocus (как в DockPopup.qml:28). Оценить после п. 3.4 (UI kit).

2.12 modules/dock/DockPopup.qml:22-27, TaskPreview.qml, FolderPopup.qml, modules/spotlight/Spotlight.qml:325 — визуальный баг/архитектура — средняя.
  Карточки дока (превью окон, стек папки) — PopupWindow без блюра, с прозрачностью unblurredPopupOpacity=0.95 (Appearance.mjs:160), тогда как все меню — стекло 0.4 с блюром (glassTintOpacity).
  Сценарий: навести на иконку запущенного приложения — карточка почти непрозрачна рядом с прозрачным стеклянным доком и стеклянными меню.
  Исправить: BackgroundEffect.blurRegion: Region { item: card; radius: Theme.metrics.popupRadius } на PopupWindow (attached принимает WindowInterface, факт 3). Предположение, что KWin применит blur к xdg_popup — проверить в ВМ (меню Plasma так блюрятся).

## 3. Архитектура: Quickshell поверх живого plasmashell

Что делает plasmashell здесь: обои и значки рабочего стола (patched Folder View), Klipper (clipboard.patch), глобальные действия Plasma. Панелей нет (layout.js пустой).

3.1 services/NotificationService.qml:14-18, 57-60; FileOperations.qml — архитектура/риск — средняя.
  Quickshell владеет org.freedesktop.Notifications/JobViewServer/kuiserver как не-master с AllowReplacement (факт 7). Если plasmashell когда-либо поднимет апплет уведомлений
  (восстановленный plasma-org.kde.plasma.desktop-appletsrc со старой панелью/треем; ручное добавление виджета), он отберёт имена. Quickshell получит serviceOwnershipLost/Server.valid=false,
  а шелл молча перестанет показывать баннеры и задачи KIO: в NotificationService.qml:57-60 валидность лишь перерасчитывает inhibition, пользователю ничего не показывается.
  Исправить: (а) закрепить, что у plasmashell нет апплетов уведомлений/трея (проверить, что в plasma-org.kde.plasma.desktop-appletsrc их нет; при необходимости чистить appletsrc декларативно через plasma-manager);
  (б) при Server.valid===false показать явную индикацию и попытку перерегистрации. Раннюю доставку уведомлений покрывает штатный plasma_waitforname (факт 8) — отдельная активация не нужна.

3.2 services/FolderContents.qml:1-2 — архитектура/риск — средняя.
  Док зависит от org.kde.private.desktopcontainment.folder из plasma-desktop, который здесь же патчится тремя патчами (packages/plasma-desktop/default.nix). Приватный UI-ориентированный FolderModel (выбор, действия, previews)
  меняется между минорами Plasma, ошибки видны только в рантайме. Альтернатива из аналогов: NextKde не использует FolderModel вообще (DesktopFilesService + собственные .mjs-модели с node-тестами).
  Оценка: оставить FolderModel для дока (нужны trash:/ и превью), но не расширять его использование, и держать smoke-проверку «модуль импортируется» в CI (п. 5.2).

3.3 packages/plasma-desktop/desktopmenu.cpp:33-47 — архитектура/связность — средняя.
  Плагин plasmashell на каждый ПКМ создаёт новый QQmlEngine и загружает QML Quickshell из $XDG_RUNTIME_DIR/new-ui-shell или ~/.config/quickshell/new-ui. Контракт неявный:
  modules/desktop/PlasmaMenu.qml и всё design/ShellMenu*.qml, Theme.qml, PopupSurface.qml должны оставаться без импортов Quickshell и qs.* (иначе меню на рабочем столе молча не откроется, return false -> штатное QMenu).
  Ничто не проверяет этот инвариант. Исправить: выделить design/ в самостоятельный QML-модуль без Quickshell (это и есть UI kit, п. 5.4) и добавить в check-shell-resources.py запрет `import Quickshell|qs\.` в design/ и modules/desktop/.
  Альтернатива (NextKde): plasmashell только хост обоев с голым org.kde.desktopcontainment, значки рисует Quickshell — тогда патчи plasma-desktop не нужны, но придётся переписать сетку, DnD, переименование, превью. Не рекомендую без отдельной задачи; зафиксировать как вариант.

3.4 packages/shell-material/* — см. раздел 6.

3.5 Две оболочки: что грозит и как у аналогов.
  Память: два Qt Quick/GL-контекста (по замеру Aurora ~110 МБ на процесс только контекст). Перезапуск plasmashell (Restart=on-failure, StartLimitBurst=3) не должен ронять Quickshell — сейчас не роняет
  (юнит PartOf=graphical-session, зависимость только After=). Конфликты имён D-Bus — п. 3.1. Горячие клавиши: plasmashell регистрирует «activate application launcher»=Meta — п. 4.3.
  Аналоги: NextKde — plasmashell с подменённым ShellPackage + собственный C++-демон kos-platform + Go-демон + KWin-плагины; Aurora — «поверх» + ps + временные KWin-скрипты; macos-tahoe-liquid-kde — только плазмоиды (без Quickshell).
  Вывод: схема «Quickshell + plasmashell-хост» — норма для Plasma; уникальность этого репозитория — патч plasma-desktop ради меню.

## 4. Запуск

4.1 nixos/quickshell.nix:61-80 — костыль/архитектура — средняя.
  Production-юнит содержит dev-ветку (NEW_UI_SHELL_SOURCE): rsync-цикл каждые 0.4 с + qsb + рестарт юнита из самого юнита. В реальном сеансе (nhs) ветка не нужна: preview/default.nix:20 задаёт переменную только для vmVariant.
  Риски: dev-логика в каждом production-юните, фоновый bash-цикл живёт в cgroup шелла, юнит называется new-ui-dock, хотя это вся оболочка (и namespace слоя панели тоже "dock", StatusBar.qml:21).
  Исправить: production = «ExecStart=qs -p /etc/xdg/quickshell/new-ui» без bash; dev-режим вынести в preview/vm.nix (отдельный юнит new-ui-shell-dev с rsync/path-unit), имя юнита new-ui-shell.

4.2 nixos/quickshell.nix:50-85 — баг — высокая (предположение, проверить).
  Скрипт юнита содержит только строку /etc/xdg/quickshell/new-ui, не store-путь дерева QML. Правка одних QML-файлов не меняет определение юнита; switch-to-configuration (do_user_switch в nixpkgs) перезапускает пользовательские
  юниты лишь по изменению их определения. Сценарий: изменил QML, nhs прошёл, а на экране прежняя оболочка до релогина или ручного рестарта; Quickshell не видит новый symlink /etc/xdg (watch идёт по старым store-файлам).
  Проверка: systemctl --user show -p ActiveEnterTimestamp new-ui-dock до и после nhs с правкой только QML. Исправить: restartTriggers = [ config.environment.etc."xdg/quickshell/new-ui".source ] (+ плагины shell-material/application-launcher —
  сменившийся .so тоже требует рестарта).

4.3 nixos/quickshell.nix:12-15, 34-42, 82; nixos/spotlight-shortcut.py — костыль — средняя.
  Meta -> Spotlight: .desktop в share/kglobalaccel + ExecStartPost python (kglobalaccel: do_register/unregister, set_foreign_shortcut_keys, откат), 5-секундный таймаут, префикс «-» в ExecStartPost глушит любую ошибку.
  Сценарий: kglobalaccel не успел подняться или API чуть изменился — шорткат молча не назначен, в юните зелёный статус, пользователь жмёт Super и ничего не происходит.
  Штатная замена (проверено по модулю): plasma-manager programs.plasma.hotkeys.commands.spotlight = { key = "Meta"; command = "<qs ipc ...>"; } (modules/hotkeys.nix пишет kglobalshortcutsrc + .desktop-action)
  и programs.plasma.shortcuts.plasmashell."activate application launcher" = "none". Предположение (проверить в ВМ): kglobalaccel принимает «Meta» как единственную клавишу для этого действия. Это убирает python-скрипт, readlink и ExecStartPost.
  Нативного пути нет (факт 4). Аналоги используют тот же паттерн «Exec: qs ipc call» (NextKde ShortcutsService.qml), постоянная регистрация действия через org.kde.plasma.workspace.dbus (asyncCall doRegister/setShortcut + SignalWatcher на сигнал компонента kglobalaccel) — теоретически без спавна процесса, но не проверено.
  Задержка: каждое нажатие порождает bash+readlink+qs ipc (процесс Qt): замерить, если ощущается лаг.

4.4 nixos/quickshell.nix:57 (enableDefaultPath=false), Process/execDetached в QML — костыль — средняя.
  QML вызывает по имени: pw-dump, busctl, kioclient, ktrash6, kcmshell6, dolphin, shell-appmenu и т.д. PATH приходит из сеанса (import-environment), а не объявлен зависимостью юнита.
  Сценарий: смена профиля окружения или запуск юнита до импорта окружения — Process.FailedToStart, ServiceProcess крутит ретраи каждые 2 с (п. 2.6).
  Исправить: systemd.user.services.<n>.path = [ pipewire systemd kdePackages.kio ... ] (path добавляется и при enableDefaultPath=false) или обёртка qs через makeWrapper --prefix PATH.

4.5 nixos/quickshell.nix:52-55 — неоптимально — низкая (предположение).
  QSG_RENDER_LOOP=basic на весь процесс: все окна (по 2-6 на экран) рендерятся в GUI-потоке последовательно, JS-анимации (увеличение дока) делят поток с рендером.
  Комментарий в коде мотивирует «popup на том же потоке», но влияние на плавность не измерено. Проверить: ВМ/хост, QSG_RENDER_TIMING=1, сравнить с threaded при 2 мониторах; если нужен basic только для popups — это известное ограничение Qt Wayland, зафиксировать ссылкой.

4.6 nixos/quickshell.nix:53 — неоптимально — низкая.
  QS_DISABLE_FILE_WATCHER=1 в production: конфиг в /nix/store, inotify-наблюдатели ~150 файлов и FileView в shell.qml:16-19 бесполезны (NextKde делает так в kos-shell.service).

4.7 shell.qml:15-20 — костыль — низкая.
  Quickshell не наблюдает .mjs, поэтому FileView + Quickshell.reload(false). Это сознательный размен ради единого Appearance.mjs для Nix и QML (хорошее решение, п. «Что хорошо»); в production отключается через watchFiles (п. 4.6).

Нативный `qs -p` с hot reload: на хосте работает как есть (inotify, Quickshell.reload), если дерево лежит на обычной ФС и шейдеры уже скомпилированы в .frag.qsb. rsync нужен только из-за virtiofs
и qsb — то есть чисто ВМ-проблема (подтверждает п. 4.1).

## 5. Сравнение с аналогами и что перенять

| Аспект | Здесь | Аналоги | Что перенять |
|---|---|---|---|
| Разбиение | design -> services -> modules, слои чистые (services не импортируют modules); два нарушения: spotlight импортирует statusbar (Spotlight.qml:7), statusbar -> notifications | NextKde: shell/ + platform/ + services/ + shared/qml, правило «shell не выполняет системные команды»; DMS: Modules/Services/Widgets | зафиксировать слои проверкой (скрипт в checks), PopupFocus и общие виджеты statusbar вынести в design |
| Службы | 14 файлов, 8 синглтонов + DI через свойства | mac: services/ + тесты со стабами; caelestia: C++-плагин Services/Config/I18n | единое правило синглтон/экземпляр (п. 2.10) |
| Настройки | два ini через QtCore.Settings: shell.ini (язык), dock.ini (иконки, закрепления, история, папки, видимость) | end-4: Config.qml (JsonAdapter) + Persistent.qml (состояние отдельно); DMS: SettingsData + SessionData JSON; caelestia: JSON через C++ | п. 5.1 |
| i18n | JSON-каталоги как QML-синглтоны + проверка ключей и %N в flake check (check-shell-resources.py:23-37) | DMS: PO + экспорт + Go-инструменты; NextKde: I18n.tr + собственные JSON; caelestia: C++ I18n | текущее решение лучше большинства; не хватает только множественных чисел (нет plural, сейчас формулировки их обходят) |
| Горячая перезагрузка | Quickshell.reload + rsync-цикл (только ВМ) | у всех: нативный qs -p; NextKde dev-режим kosctl dev | п. 4.1 |
| Тесты | flake check: qmlcachegen (синтаксис) + ключи i18n + роли палитры | mac: 127 файлов, офскрин-смоук со стабами Quickshell-модулей (backend-audio.test.sh); NextKde: node-тесты .mjs + CTest + ВМ; DMS: 344 тест-файла (.mjs, Go) | п. 5.2 |
| Платформенный слой | python-помощники + C++-плагины | NextKde: резидентный kos-platform с версионируемым JSONL-контрактом; noctalia ушла в нативный C++ | не нужно копировать; но унифицировать протокол помощников (общий bus_commands.py уже есть — хорошо) |

5.1 settings/ShellPreferences.qml:5, services/DockPreferences.qml:8 — архитектура — средняя.
  QtCore.Settings(ini): порядковые номера enum на диске (комментарий в DockPreferences.qml:4 сам признаёт), конфиг и состояние (launchers, history, separators, folders) в одном файле,
  нет перечитывания при внешней правке, нельзя управлять из Home Manager (в репо всё остальное декларативно), два файла и два места записи (TaskService.qml:166-170 пишет launchers и вызывает sync() вручную).
  Исправить: FileView + JsonAdapter. Конфиг (iconSize, hideMode, language, ...) — ~/.config/quickshell/new-ui/config.json (HM/Nix может генерировать значения по умолчанию), состояние
  (launchers/history/folders/separators) — Quickshell.statePath("dock.json"); enum — строками. Нужна одноразовая миграция из ini. Приоритет — после п. 4.2.

5.2 checks/default.nix:7-10 — неоптимально — средняя.
  qmlcachegen --only-bytecode проверяет только синтаксис. Опечатка в имени свойства/роли/импорте приватного плагина KDE проходит flake check и падает в рантайме (особенно после flake update Plasma).
  Проверено: qmllint с -I на lib/qt-6/qml из quickshell, plasma-workspace, plasma-desktop, powerdevil, kirigami и собранные NewUi.* РАЗРЕШАЕТ KDE-модули, но не qs.* (в i18n/, modules/* нет qmldir; Quickshell синтезирует их сам),
  и шумит (UntypedObjectModel.values, unqualified). Предложение: промежуточный каталог с qs/ и сгенерированными qmldir, qmllint только на категории import/unresolved-type/missing-type/missing-property в services/ и design/;
  плюс смоук в стиле mac: сервисы со стабами Pipewire/Networking, offscreen qml6 (QT_QPA_PLATFORM=offscreen). Чистую логику (TaskService.windowsAt, DockMetrics, фильтры SpotlightSearch) выносить в .mjs
  и тестировать node (как NextKde/DMS). Это дешёвый перенос, закрывает основной риск «приватные API Plasma».

5.3 Список «что перенять»: (1) Aurora: раздел «Platform constraints and workarounds» в README — у вас факты 1, 2, 3, 6 стоит записать так же (сейчас они разбросаны по комментариям);
  (2) NextKde: запрет системных команд в QML и единый слой — достижимо постепенно (п. 2.1, 2.2, 4.3 убирают три источника); (3) mac: стабы и офскрин-тесты; (4) end-4: Persistent отдельно от Config.

5.4 UI kit — граница: design/ (562 строки) уже де-факто UI kit: Theme, Appearance.mjs (единый источник для Nix и QML — сильная сторона), GlassSurface, PopupSurface, ShellMenu*, CapsuleButton, TooltipBubble.
  Но в statusbar/ лежат потенциально общие виджеты (LevelSlider.qml, StatusButton.qml, StatusSymbol.qml, StatusPopover.qml, PopupFocus.qml; Spotlight уже импортирует qs.modules.statusbar, Spotlight.qml:7), а NewUi.Material (PopupBlur/PopupOpener/PointerPresence)
  не часть kit. Предложение: qs.design -> отдельный модуль без Quickshell (требование п. 3.3) + общие контролы; modules/* только компонуют. Детали — у агента по UI kit.

## 6. Собственные C++-плагины

6.1 shell-material/popupblur.cpp — оправдан частично — низкая.
  Зачем: Controls.Menu/Popup{popupType: Window} — окна Qt, а не Quickshell; BackgroundEffect к ним не присоединяется (qml.cpp:qmlAttachedProperties принимает только ProxyWindowBase/WindowInterface).
  Дополнительная причина: ShellMenu исполняется ещё и в plasmashell (desktopmenu.cpp), где Quickshell нет — там нужен именно KWindowEffects. Для окон Quickshell штатный BackgroundEffect+Region лучше (см. 2.12).
  Недочёты: popupblur.cpp:27 — пересчёт региона на каждый afterAnimating; :129-131 QPainterPath::toFillPolygon() даёт ломаную вместо дуги (виден «ступенчатый» блюр на углах при больших радиусах и дробном масштабе, предположение — проверить на 1.5x/2x);
  Region{radius} в Quickshell делает то же дешевле для окон Quickshell. Оставить, ограничить документацией «только для Controls-попапов и plasmashell».

6.2 shell-material/popupopener.cpp:19 — оправдан — низкая.
  Глобальный event filter на QCoreApplication на время открытого меню, чтобы повторный клик по кнопке закрывал меню, а не «закрыл и тут же открыл». Детерминированно; QML-альтернатива — таймстамп закрытия
  (игнорировать клик в течение ~100 мс после closed) — короче, но эвристична. Оставить; фильтр уже включается только при active.

6.3 shell-material/pointerpresence.cpp — оправдан — низкая.
  Hover для автоскрытия панели при грабе нативного popup (StatusBar.qml:50-55 комментарий). Допустимо; три класса в одном плагине с общей CMake-целью — нормальная гранулярность.

6.4 application-launcher/applicationlauncher.cpp — оправдан, образцово — информационно.
  KIO ApplicationLauncherJob/CommandLauncherJob/OpenUrlJob дают startup-notification и activation-token (иначе приложения запускаются без фокуса), D-Bus-активацию, терминальные .desktop, действия.
  Quickshell DesktopEntry.execute()/execDetached этого не делают. Принудительное закрытие через pidfd + проверка окна у KWin (cpp:85-143) — аккуратно (защита от PID reuse).
  Риск: плагин линкует KIO в процесс Quickshell — сборка должна идти против той же Qt, что qs (в Nix так и есть).

## 7. Что сделано хорошо (не ломать)

- Единый источник токенов Appearance.mjs: читают QML, Nix (appearance.nix), Firefox/Telegram/GTK/Kvantum/SDDM; проверка ролей и цветов в flake check.
- i18n как QML-синглтоны из JSON с статической проверкой ключей и %N (checks/check-shell-resources.py).
- Окна и миниатюры через libtaskmanager + ScreencastingRequest + PipeWireSourceItem — тот же стек, что у Plasma; у аналогов костыли (ps, KWin-скрипты, демоны).
- Quickshell.Networking/Bluetooth/Pipewire/UPower/Mpris/SystemTray — встроенное, без процессов.
- Версионирование ответов помощников (ApplicationMenu.version), единый bus_commands.py с завершением по EOF stdin.
- Запуск приложений через KIO (activation tokens), force quit через pidfd.
- Слои design -> services -> modules почти без обратных зависимостей; IPC-вход (spotlight toggleApps) один и явный.
- BackgroundEffect.blurRegion на layer-shell окнах (StatusBar.qml:34, DockWindow.qml:89, Spotlight.qml:27) — штатный путь; PopupBlur ограничен popup-окнами.
- Использование D-Bus activation Plasma для уведомлений (plasma_waitforname) — ничего не надо городить.

## 8. Топ-5 по важности

1. nixos/quickshell.nix:50-85 — нет restartTriggers: после nhs правки QML/плагинов не применяются до релогина (предположение, проверить ActiveEnterTimestamp); заодно убрать dev rsync-ветку из production-юнита.
2. services/NotificationService.qml + libnotificationmanager (факт 7): Quickshell — не-master владелец org.freedesktop.Notifications/JobViewServer; plasmashell с апплетом уведомлений молча отберёт имена — закрепить и показывать состояние.
3. nixos/spotlight-shortcut.py + ExecStartPost=-: Meta назначается python-скриптом с тихим отказом — заменить на plasma-manager hotkeys.commands + shortcuts.plasmashell (проверить Meta в ВМ).
4. services/KeepAwake.qml + helpers/keep-awake.py -> InhibitionControl из org.kde.plasma.private.batterymonitor (удаляет python-процесс и дублирование с Plasma); по аналогии SessionManagement вместо busctl.
5. checks/default.nix: добавить qmllint-гейт (по import/unresolved-type) и смоук со стабами + .mjs-тесты; зафиксировать инвариант «design/ и modules/desktop/ без Quickshell» — иначе приватные API Plasma ломаются только в рантайме.
