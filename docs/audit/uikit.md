# Аудит оболочки: дублирование кода и UI kit

Охват: desktop/quickshell/** (design/, modules/, services/) и desktop/packages/sequoia-theme/session/*.qml. Багами не занимался. Пути ниже относительны desktop/quickshell/, если не сказано иное. Все номера строк сверены по текущему дереву (master, d5dec62).

## 0. Как устроено сейчас (чтобы оценки были понятны)

- Данные: design/Appearance.mjs (JSON внутри export default) — единственный источник; его читают Nix (desktop/appearance.nix), Quickshell (design/Theme.qml) и экраны сеанса (копия в sequoiaArtwork, packages/sequoia-theme/default.nix:166-168).
- Theme.qml — синглтон с четырьмя полями типа var (metrics, scheme, palette, materials) плюс textFont и controls (ShellPalette). Доступ вида Theme.palette.text.label — строки "#AARRGGBB" из JS-объекта, без типов.
- design/ содержит 11 файлов: CapsuleButton, ControlBackground, GlassSurface(+.frag), PopupSurface, ShellMenu, ShellMenuItem, ShellMenuSeparator, ShellPalette, TooltipBubble, Theme. Всё остальное UI лежит в modules/<окно>/.
- Три среды исполнения используют одни и те же файлы: процесс Quickshell (qs.design), plasmashell (PlasmaMenu.qml грузится отдельным QQmlEngine из C++ packages/plasma-desktop/desktopmenu.cpp:32-50, поэтому там относительный import "../../design", modules/desktop/PlasmaMenu.qml:2) и экраны сеанса SDDM/KScreenLocker (Appearance.mjs + скопированный StatusIndicators.qml). Это главный аргумент за то, что kit должен быть переносимым.
- Проверка: desktop/checks/default.nix запускает qmlcachegen по каждому .qml (синтаксис) и desktop/checks/check-shell-resources.py (ключи переводов и существование Theme.metrics.*/Theme.palette.*/Theme.materials.* по regex; materials должны совпасть с использованными ровно). Литералы размеров/цветов не проверяются.

## 1. Перечень дублирования

Формат: путь:строка — категория — серьёзность — что и как проявляется — как исправить.

### D1. Кнопка-со-всплывающей-панелью: 7 копий + 8 ручных якорей
- modules/statusbar/VolumeButton.qml:23-27, FileOperationsButton.qml:19-24, RemovableDevicesButton.qml:36-41, CaptureActivityButton.qml:49-54 (+ :23-30), ClockButton.qml:64-69 и :77-81, StatusTray.qml:74-79, StatusBar.qml:186-201 (ControlCenter) — дублирование — высокая.
  Каждая копия: StatusButton + required property Item popupAnchor + StatusPopover с parent: button.popupAnchor + closePolicy + selected: popup.visible + onClicked: selected ? close() : open().
- modules/statusbar/StatusBar.qml:57-96 — дублирование/архитектура — высокая: восемь StatusPopoverAnchor, у каждого x считается вручную как indicators.x + fixedIndicators.x + [systemIndicators.x] + button.x (строки 59, 64, 69, 74, 79, 84, 89, 94). Любое изменение вложенности Row ломает все восемь; сценарий: добавили обёртку в fixedIndicators — popup всех кнопок встаёт со смещением.
- Копии различаются непоследовательно: popupFocus.remember()/restore() есть только у Capture, ControlCenter, Clock (CaptureActivityButton.qml:27, ControlCenter.qml:27/37, ClockButton.qml:29/69). У Volume, FileOperations, RemovableDevices, tray overflow фокус не запоминается и не возвращается — такое различие, скорее всего, не задумано, а получилось от копирования.
- Исправление: компонент kit PopoverButton (BarButton + Popover, якорь создаётся внутри и вычисляет x через mapToItem(panel.contentItem), вместо ручных сумм) — см. раздел 3, пример A.

### D2. closePolicy и Escape
- Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent написано 9 раз: notifications/NotificationCenter.qml:18, statusbar/StatusTray.qml:77, ControlCenter.qml:21, CaptureActivityButton.qml:52, VolumeButton.qml:26, FileOperationsButton.qml:22, ClockButton.qml:68 и :80, RemovableDevicesButton.qml:39 — дублирование — средняя. Положить значение по умолчанию в Popover.
- Дополнительный Shortcut "Escape" как обход (ClockButton.qml:70-75, :82-86; dock/DockPopup.qml:28; spotlight/Spotlight.qml:106-110) — костыль/дублирование — средняя. У остальных popover Escape обеспечивает только closePolicy; у двух popover часов стоит двойная защита. Если обход нужен (из-за Popup.Window без фокуса), он должен жить в Popover один раз; если не нужен — убрать.

### D3. Прокручиваемое содержимое popover с ограничением высоты
- statusbar/FileOperationsButton.qml:24 и :26-31; RemovableDevicesButton.qml:41 и :43-48; ControlCenter.qml:19-20 и :90-95 — дублирование — средняя. Один и тот же блок Controls.ScrollView { clip; contentWidth: availableWidth; ScrollBar.horizontal.policy: AlwaysOff; ColumnLayout { width: scroll.availableWidth } } и height: Math.min(contents.implicitHeight, N) + topPadding + bottomPadding, N = 350/350/440 (литералы).
- Исправление: Popover { scrollable: true; maxContentHeight: 350 }, содержимое кладётся прямо в него.

### D4. Заголовки секций: 9 вариантов, три разных начертания
- statusbar/SoundDeviceList.qml:16-22 (DemiBold), LevelSlider.qml:15-24 (DemiBold), FileOperationsButton.qml:37-41 (DemiBold), RemovableDevicesButton.qml:72-78 (DemiBold), CaptureActivityButton.qml:76-82 (DemiBold), ControlCenter.qml:110-115 (DemiBold), WifiPage.qml:156-163 (font.bold), BluetoothPage.qml:88-95 (font.bold), notifications/NotificationCenter.qml:92-101 (Font.Bold, 16 px) — дублирование + визуальная несогласованность — средняя.
  Сценарий: открыть Пункт управления → Звук (DemiBold) и затем Wi-Fi (Bold): заголовки страниц разной жирности.
- Исправление: SectionHeader (Label с ролью heading) один раз.

### D5. Вторичный и статусный текст
- Блок Text { font.family: Theme.textFont; font.pixelSize: …; color: …secondaryLabel; textFormat: PlainText; wrapMode } повторяется: statusbar/WifiPage.qml:173-181 и :259-268 (ошибка), BluetoothPage.qml:108-121 и :145-154, ConnectivityRow.qml:36-45 и :48-54, FileOperationRow.qml:82-98 и :127-135, SoundDeviceList.qml:23-29, FileOperationsButton.qml:42-48, spotlight/Spotlight.qml:309-317, ControlCenter.qml:65-79 — дублирование — средняя. Всего 38 строк font.family: Theme.textFont, 31 textFormat: Text.PlainText, 15 строк с text.secondaryLabel, ~61 строка размера/веса шрифта.
- Смесь Text (не наследует шрифт) и Controls.Label (наследует от popup): в одном и том же файле (FileOperationRow.qml:75-135) выбор между ними случаен, из-за чего размер в части строк берётся из Theme.metrics.type.caption, а в других — из шрифта popup.
- Исправление: kit Label { role; tone }.

### D6. Строка списка / плитка / переключатель выбора
- statusbar/ConnectivityRow.qml:6-64 (Button: заголовок + detail + действие, фон ControlBackground radius 7), ControlCenter.qml:41-88 (локальный Tile: заголовок + detail + шеврон, фон ControlBackground radius 7, высота 50), SoundDeviceList.qml:32-71 (ItemDelegate с галочкой в левом поле), spotlight/Spotlight.qml:216-239 (сегмент-кнопка: ControlBackground radius 7, checked → inactiveBackground), spotlight/SpotlightEntry.qml:32-36 (собственный Rectangle radius 9) — дублирование — высокая. Пять реализаций одной идеи «строка со состояниями hover/pressed/focus/selected» с тремя разными радиусами.
- SoundDeviceList.qml:58-70 повторяет галочку из design/ShellMenuItem.qml:45-51 (Text "✓" в левом поле leftPadding) — дублирование — низкая.
- Исправление: kit ListRow (+ вариант tile) и Highlight (слой состояний).

### D7. ShellMenuItem, используемый как кнопка вне меню
- statusbar/SoundPopover.qml:21-29, ControlCenter.qml:215-226 (два раза), RemovableDevicesButton.qml:82-108 — дублирование — средняя: везде highlighted: hovered || visualFocus (5 строк: RemovableDevicesButton.qml:89,106; SoundPopover.qml:24; ControlCenter.qml:218,224). RemovableDevicesButton.qml:91-98 дополнительно копирует contentItem из ShellMenuItem, чтобы убрать «›»/шорткат.
- Исправление: ShellMenuItem { standalone: true } (highlighted считает сам), либо ListRow с вариантом menuRow.

### D8. Разделитель
- statusbar/SoundPage.qml:11-15, SoundPopover.qml:14-19, spotlight/Spotlight.qml:198-203 — Rectangle { height: 1; color: state.separator }; плюс design/ShellMenuSeparator.qml:7 — дублирование — низкая. Исправление: kit Separator.

### D9. Дорожка + заливка
- statusbar/LevelSlider.qml:33-47 (дорожка 17 px, заливка text.document), FileOperationRow.qml:111-124 (ProgressBar 5 px, заливка control.accent), dock/DockTile.qml:86-92 (5 px, радиус 2, заливка accent) — дублирование — низкая. Заливка слайдера берёт цвет роли text.document (белый документа) — роль не по смыслу (нужна control.fill).

### D10. Круглые иконочные кнопки и символы вместо иконок
- notifications/NotificationCard.qml:315-320 и :324-340 (кнопка «×», 20 px), NotificationCenter.qml:106-115 — CapsuleButton { round: true; text: "×" } ×3 — дублирование — низкая.
- Символы Unicode как иконки: "‹"/"›" CalendarPopup.qml:31,38 и ControlCenter.qml:106,76 (размер 17 литералом), design/ShellMenuItem.qml:34 и :49 ("›", "✓"), "×" (см. выше), "⏮ Ⅱ ⏵ ⏭" ControlCenter.qml:210-212 — костыль/визуальный риск — средняя: рисунок и метрики зависят от того, какой шрифт подставит Qt для символа; остальные иконки панели нарисованы Shape (StatusSymbol). Сценарий: шрифт без U+23EE и U+23F5 → медиакнопки в Пункте управления рисуются из другого шрифта с другим весом и высотой.
- NotificationCard.qml:251,264,270 — width: Math.min(implicitWidth, buttons.width) трижды: поведение «кнопка не шире строки» должно быть свойством Button.

### D11. Подсказки: два механизма и пять задержек
- Свой TooltipBubble: statusbar/TrayTooltip.qml:29, dock/DockWindow.qml:184-200, spotlight/Spotlight.qml:345-358. Штатный Controls.ToolTip: notifications/NotificationCenter.qml:111-113 (Basic, delay 500), dock/FolderPopup.qml:70-71 (Fusion, без задержки) — визуальная несогласованность — средняя: штатный ToolTip без стиля Sequoia (нет стрелки, иной фон).
- Логика «наведение + задержка» написана отдельно: statusbar/TrayItemButton.qml:21-32 (500 мс), dock/DockWindow.qml:201-208 (300 или 450 мс), spotlight/Spotlight.qml:246-271 и :340-343 (700 мс), dock/DockTile.qml:156-163 (650 мс, превью). Пять значений без общего токена.
- Исправление: kit Tooltip (target, text, description, delay из Theme.motion) + хост (окно слоя для панели, внутри окна для дока/Spotlight).

### D12. Заливка «стекла» и поверхности: пять копий формулы и три механизма размытия
- Qt.alpha(Theme.palette.surface.X, Theme.materials.glassTintOpacity | unblurredPopupOpacity): design/PopupSurface.qml:7, ShellMenu.qml:37, GlassSurface.qml:77, dock/TaskMenu.qml:67, spotlight/Spotlight.qml:325, dock/DockPopup.qml:25 (+ packages/sequoia-theme/session/SessionMenu.qml:17) — дублирование — средняя.
- dock/DockPopup.qml:22-27 — собственный Rectangle (radius popupRadius, fill popover, border strongBorder) вместо PopupSurface: нужен вариант без размытия, которого в kit нет.
- Spotlight.qml:324-326 (pinMenu с popupType: Item) всё равно создаёт PopupSurface → PopupBlur внутри окна слоя; из-за popupOnly: true (по умолчанию) блюр не применится (design/PopupSurface.qml:5, packages/shell-material/popupblur.cpp:updateWindow — только scene->type() == Qt::Popup), т. е. безвредно, но показывает, что вариант «без блюра» выражен в коде обходом. Предположение, проверяется чтением popupblur.cpp.
- Три способа задать область размытия: GlassSurface.qml:19-61 (полоски Region по контуру «плавного» скругления Figma), PopupBlur (C++ KWindowEffects, обычный RoundedRect через toFillPolygon, packages/shell-material/popupblur.cpp), ручной Region у панели (statusbar/StatusBar.qml:30-40). Геометрия углов разная: GlassSurface — сглаженные углы Figma (60%), PopupSurface/NotificationSurface/ShellMenu — обычный круговой radius. Сценарий: рядом лежат док (сглаженный угол r16) и карточка уведомления (круговой r16) — у карточки угол выглядит «жёстче».
- Исправление: kit Surface { material; radius; blurred } с одним способом получить область размытия (общий генератор контура). 

### D13. Выноска с «хвостиком»
- design/TooltipBubble.qml:26-55 (контур из трёх частей, Shape, обводка и тень) и dock/TaskMenu.qml:49-84 (контур меню с хвостиком, Shape, PopupBlur) — дублирование — средняя: две реализации одного и того же приёма (тело + стрелка + обводка + размытие), с разными константами (1.5/5.5/9.5 против 0.5/8/1).
- Исправление: kit Callout { tailX; tailDirection } — на нём и Tooltip, и TaskMenu.

### D14. Динамические меню: четыре реализации сборки пунктов
- desktop/PlasmaMenu.qml:46-77 (Instantiator + createObject + insertMenu/insertItem; пункты из QAction), statusbar/ExportedMenu.qml:31-72 (то же для dbusmenu и QsMenuOpener), statusbar/KeyboardLayoutMenu.qml:9-25, dock/TaskMenu.qml:102-111; через Repeater: statusbar/DesktopMenu.qml:22-29, dock/DockSettingsMenu.qml:13-23 и :27-37 — дублирование — высокая. Первые две — почти один и тот же текст (slot.insert, isMenu/sub, рекурсивное Qt.createComponent(Qt.resolvedUrl("…Menu.qml")), Binding на text/enabled/checkable/checked, onObjectRemoved с двумя ветками).
- design/ShellMenu.qml не знает про динамические модели, поэтому каждый потребитель пишет Instantiator сам.
- Исправление: kit DynamicMenu с адаптером (isSeparator, isSubmenu, text, enabled, checkable, checked, shortcut, children, trigger); ExportedMenu и PlasmaMenu превращаются в два адаптера по 20 строк. Радио-меню (локальный ChoiceMenu, dock/DockSettingsMenu.qml:8-24, плюс KeyboardLayoutMenu и меню размера :25-37) — в kit как RadioMenu.

### D15. Обход «невидимый пункт всё равно занимает место»
- height: visible ? implicitHeight : 0 — 11 раз: dock/TaskMenu.qml:99,114,135,146,151,158,166; dock/StackTile.qml:32,39; statusbar/KeyboardLayoutMenu.qml:28; statusbar/ApplicationBar.qml:136 — костыль — средняя. Забыв строку, получают пустую строку меню. Исправление: один раз в ShellMenuItem и ShellMenuSeparator (height: visible ? implicitHeight : 0), строки в потребителях удалить.

### D16. Геометрия «панель под строкой меню»
- design/ShellMenu.qml:9-27 (topInset = menuBarPopupGap, topPadding, margins 4, palette, font, popupType Window), statusbar/StatusPopover.qml:5-16 (то же + x: parent.width - width), statusbar/ApplicationBar.qml:78-83 (topInset ставится снаружи в onMenuChanged), notifications/NotificationCenter.qml:17-27 (Popup.Window, margins 4, x: parent.width - width, y: parent.height + gap + 6 — другим способом), statusbar/TrayTooltip.qml:14-18 — дублирование — средняя. NotificationCenter не использует StatusPopover, хотя повторяет его настройки; отличается только фоном (background: Item {}) и «+6».
- Исправление: Popover { chrome: false } для центра уведомлений; единое правило отступа от панели (Theme.size.barPopupGap).

### D17. Окна: шаблонный корень
- statusbar/StatusBar.qml:18-29, dock/DockWindow.qml:77-89, spotlight/Spotlight.qml:19-27, notifications/NotificationPopups.qml:27-38, statusbar/TrayTooltip.qml:14-27 — color: "transparent", WlrLayershell.namespace/layer, exclusionMode — дублирование — низкая. palette: Theme.controls задан только в DockWindow.qml:83, Spotlight.qml:25, DockPopup.qml:15, StatusPopover.qml:14, ShellMenu.qml:26 и NotificationCard.qml:301; у StatusBar, NotificationPopups, TrayTooltip нет. Сегодня это не видно: системный kdeglobals тоже Sequoia (desktop/appearance.nix), но с появлением второй схемы Basic-контролы в таких окнах (Switch, ScrollBar) возьмут системные цвета. Исправление: kit ShellWindow (PanelWindow с палитрой, шрифтом, прозрачным фоном).

### D18. Поля ввода
- statusbar/WifiPage.qml:223-241 (радиус 6, surface.content, рамка), notifications/NotificationCard.qml:290-308 (радиус 8, floatingInputTint, высота 26), spotlight/Spotlight.qml:143-196 (без фона, 24 px) — дублирование — низкая (три разных стиля одного поля; сценарий: пароль Wi-Fi и ответ в уведомлении выглядят как два разных продукта). Исправление: kit TextField с вариантами field, inline, search.

### D19. Необработанные Basic/Fusion-контролы
- statusbar/WifiPage.qml:165 и :246/:251 (Switch и две Controls.Button вместо CapsuleButton), BluetoothPage.qml:97 (Switch), ControlCenter.qml:210-212 (три ToolButton без фона ControlBackground), dock/FolderPopup.qml:31,45, dock/TaskPreview.qml:58,76, dock/StackTile.qml:47-62 (Fusion Dialog, Button, ToolButton, ScrollBar) — визуальная несогласованность — высокая.
- Контролы идут из двух разных стилей Qt: Basic в 23 файлах, Fusion в 3 (dock/StackTile.qml:3, TaskPreview.qml:2, FolderPopup.qml:2). Fusion-кнопки и полосы прокрутки рисуются иначе (градиенты, другие радиусы). Сценарий: в доке открыть «Очистить корзину» — диалог и кнопки в стиле Fusion, рядом меню в Sequoia. Это предположение по коду стилей; подтвердить снимком из ВМ.
- Исправление: kit Button/Switch/ScrollBar/Dialog, запретить import QtQuick.Controls.* в modules/ (кроме kit).

### D20. Списки «что открыто» вручную
- statusbar/StatusBar.qml:14-16 (popupVisible: 10 условий) и :27-29 (keyboardFocus: 7 условий, другой набор: нет volumeButton, layouts, power, tray.menuVisible) — дублирование/архитектура — средняя: два перечня, которые нужно править одновременно (возможно, различие намеренно: меню — отдельные popup-окна со своим захватом). В доке то же решено счётчиком DockHold (dock/DockHold.qml, DockWindow.qml:60-62). Два механизма для одного понятия.
- Четыре экземпляра PopupFocus с одним и тем же blocked-выражением: StatusBar.qml:181,196, ApplicationBar.qml:57, ClockButton.qml:19.
- Исправление: общий реестр открытых popup (одно свойство openCount), в который регистрирует себя Popover/ShellMenu; PopupFocus переместить в services/.

### D21. Две системы иконок и два «слоя состояний»
- Glyph: statusbar/StatusSymbol.qml (16×16, Shape, путь на имя) и statusbar/StatusIndicators.qml:79-93, 158-197, 207-224 (клавиатура, Wi-Fi, провод, питание, батарея; тот же приём — Shape + PathSvg, штрих 1.5, RoundCap) — дублирование — средняя. StatusSymbol.qml:32 зашивает цвет Theme.palette.text.label и не умеет перекрашиваться (выбранная строка Spotlight, отключённая кнопка; VolumeControl.qml:47 вместо цвета ставит opacity).
- Слой состояний: design/ControlBackground.qml (hover/pressed/focus), statusbar/BarButtonBackground.qml (только active), StatusIndicators.qml:49-53 (собственный Rectangle: selected/hover), spotlight/SpotlightEntry.qml:32-36 (selected/hover), design/ShellMenuItem.qml:42-44 — дублирование — средняя. Кольцо фокуса: ControlBackground — 1 px accent (:17), DockTile.qml:109-115 — 2 px palette.highlight, NotificationSurface — рамка accent, StatusButton — нет вообще (кроме TrayItemButton.qml:20) — четыре вида.
- Исправление: kit Glyph (name, size, color) и один Highlight; кольцо фокуса — токен.

### D22. Сеанс и оболочка
- packages/sequoia-theme/session/SessionStyle.qml:6-12 повторяет design/Theme.qml:7-11 (те же scheme/palette/materials/fonts/metrics) — дублирование — средняя.
- session/SessionMenu.qml:5-20 повторяет design/ShellMenu.qml (палитра, фон menu, радиус, обводка) — дублирование — средняя.
- statusbar/StatusIndicators.qml копируется в сеанс установщиком (packages/sequoia-theme/default.nix:168) и потому не может импортировать qs.design: ему передаются шесть дублирующих свойств (required property color foreground, highlight; string textFont; var metrics; int buttonHeight; buttonPadding, :18-23), а StatusBar.qml:143-152 заполняет их теми же токенами, которые компонент мог бы взять сам. Архитектура — средняя: файл «из modules», который на деле принадлежит kit. Теперь для сеанса есть единственный механизм переиспользования — «скопировать один файл».
- packages/sequoia-theme/default.nix:166-168 копирует Appearance.mjs и StatusIndicators.qml по одному — хрупко: любой новый общий файл придётся добавлять туда вручную.

## 2. Захардкоженные значения в modules/ (должны идти из токенов)

Сводка по rg для modules/ (design/ не считаю):

| Категория | Мест | Примечание |
| --- | --- | --- |
| Цвета-литералы (#hex, rgba) | 0 | Дисциплина цвета соблюдена: везде Theme.palette.* / Theme.materials.*. Исключение — "transparent" (25 мест, допустимо) |
| Радиус числом | 15 | 2, 2, 2 (DockTile.qml:88,91,105), 6 (WifiPage.qml:236, CalendarPopup.qml:54), 7 (ConnectivityRow.qml:58, ControlCenter.qml:82, Spotlight.qml:233), 8 (NotificationCard.qml:303, FolderPopup.qml:61, DockTile.qml:111), 9 (SpotlightEntry.qml:33), 2.5/1/1 (StatusIndicators.qml:118,128,138). Токенов три: controlRadius 4, menuRadius 8, popupRadius 14 (+notificationCardRadius 16); реально в ходу 4/6/7/8/9 |
| Размер шрифта числом | 11 | NotificationCenter.qml:97 (16), Spotlight.qml:158 (24), SpotlightEntry.qml:68 (12/14), DockTile.qml:83 (10), ApplicationBar.qml:73 (20/13), ControlCenter.qml:61 (13), :69 (12), :78 (17); в design/: CapsuleButton.qml:15 (15/11), TooltipBubble.qml:66 (14), :83 (12). Шкала type имеет три ступени (13/12/11) — ступеней 10/14/15/16/17/20/24 нет |
| Начертание (Font.Medium/DemiBold/Bold/font.bold) | ~22 | выбирается на месте, роли нет (см. D4) |
| font.family: Theme.textFont | 38 | повторяется в каждом Text; Controls.Label получают шрифт сами |
| Отступы (spacing/padding/margins) числом | 87 | NotificationCard 11, NotificationCenter 9, Spotlight 6, ControlCenter 5, StatusBar 4, CaptureActivityButton 4, FileOperationRow 4, SoundDeviceList 4, StatusIndicators 4… |
| Ширина/высота/x/y числом | 66 + 10 (Layout.preferred*/minimum*) | лидеры: StatusIndicators.qml 19, Spotlight.qml 7, NotificationCenter.qml 7; ширины popover 248/264/288/310/320 (CalendarPopup.qml:9, CaptureActivityButton.qml:53, SoundPopover.qml:8, RemovableDevicesButton.qml:40, ControlCenter.qml:18, FileOperationsButton.qml:23) без шкалы |
| Длительности анимаций | 5 | 105 (DockWindow.qml:51), 150/220 (DockTile.qml:64-65), 160 (EdgeAutoHide.qml:14 transitionDuration — токен лежит в сервисе); общего Motion нет, кривая OutCubic написана дважды (StatusBar.qml:104, DockWindow.qml:51,126) |
| Таймеры/задержки | 10 | 500 (TrayItemButton.qml:25; NotificationCenter.qml:112), 700 (Spotlight.qml:342), 300/450 (DockWindow.qml:207), 650 (DockTile.qml:158), 360 (TaskPreview.qml:47), 60 (TaskTile.qml:54), 120 (SpotlightRunner.qml:56), 30000 (WifiPage.qml:122, BluetoothPage.qml:73) |
| Прозрачность числом | 4 | design/ShellMenuItem.qml:39 (0.72), VolumeControl.qml:47 и LevelSlider.qml:38 (0.5), DockTile.qml:88 (0.7 ширины) |
| Метрики самих компонентов kit в design/ | ~35 | ShellMenu.qml:23-30 (padding 5, margins 4, overlap 3, ширина 194), ShellMenuItem.qml:10-13 (22, 21, 12, 18), CapsuleButton.qml:10-15 (11, 3, 24, 15, 11), TooltipBubble.qml:10-22 (320, 8, 5, 16, 28, 36, 13) — значения ключевые для внешнего вида, но токенов нет |

Итого порядка 250–270 литералов в modules/ и ещё около 35 в design/ в категориях «радиус, шрифт, отступ, размер, длительность». Цветов нет — это сильная сторона.

Дублирование значений: 24 px (Theme.metrics.menuBarHeight) совпадает с CapsuleButton.implicitHeight 24 (CapsuleButton.qml:13) и Spotlight.qml:228 (height: 24) без связи; 16 px размер значка повторён StatusSymbol.qml:9-10, StatusButton.qml:32 (implicitSize 16), StatusIndicators.qml (16 ×5); 20 px отступ меню в ApplicationBar берётся из токена (хорошо), а 7 px горизонтальный отступ кнопок задан дважды: StatusButton.qml:13 и StatusBar.qml:146 (buttonPadding: 7).

## 3. Оценка текущего design/ как UI kit

### 3.1. Токены: Appearance.mjs → Theme.qml → компоненты
- Хорошо: одно место правды для Nix, Quickshell и сеанса; формат понятен обеим сторонам (appearance.nix:5-7); check-shell-resources.py ловит несуществующие ключи; палитра названа по ролям NSColor, а не по цветам.
- Плохо (архитектура, средняя): Appearance.mjs смешивает три разных слоя — (а) сырые роли и материалы (palette.*, materials.*), (б) метрики нативных тем (dolphinPlaces.*, windowFrame.*, cursorSize, blur.*), (в) метрики UI оболочки (type.*, controlRadius, menuRadius, popupRadius, menuBarHeight, notification*). Для (в) нет места: любая новая роль (радиус строки, длительность, толщина кольца фокуса) просится в metrics рядом с radius окна Dolphin.
- Theme.qml: четыре поля типа var; доступ Theme.palette.text.label — вложенный JS-объект. Опечатка (Theme.palette.text.lable) не даёт ошибки компиляции, значение undefined превращается в прозрачный/чёрный цвет; ловит её только regex check-shell-resources.py (и только для разрешённых префиксов Theme.palette/metrics/materials). Типизированные readonly property color/real/font в QtObject-группах проверит qmllint, и биндинги быстрее (нет разбора строки #AARRGGBB на каждое обращение). Серьёзность: средняя.
- Роли используются не по смыслу, потому что нужных ролей нет: заливка слайдера = text.document (LevelSlider.qml:45), «подключено/выбрано нейтрально» = selection.inactiveBackground (ConnectivityRow.qml:59, Spotlight.qml:234), плита дока = surface.sidebar (GlassSurface.qml:77), штрих стекла лежит в materials.dock.* (GlassSurface.qml:78-79), хотя им пользуется и Spotlight. Название «dock» путает: на самом деле это материал glass.
- Шкала типографики: body 13 / supporting 12 / caption 11 — три ступени, 7 реальных размеров. Нет ролей title, heading, display, а также начертаний (Medium/DemiBold/Bold в литералах).
- Нет токенов движения (длительности, кривая, reduce-motion; в ROADMAP «Визуальная доводка» пункт «уменьшение анимации»), нет кольца фокуса, нет шкалы отступов, нет размеров элементов (высота строки меню 22, кнопки 24, плитки 50, иконки 16/28/50).
- ShellPalette.qml: значений не дублирует (чистое отображение токенов в Palette) — удачно. Два замечания: (1) он не задаёт роли dark/mid/midlight/light/shadow/toolTip*, из которых Basic-стили берут цвета Switch, ScrollBar, ProgressBar, Slider; они выводятся Qt из window/button автоматически (предположение: проверить снимком, что дорожка Switch в WifiPage.qml:165 нужного тона); (2) один и тот же disabled-цвет задан и в палитре (ShellPalette.qml:18-20), и вручную в компонентах (CapsuleButton.qml:20, ShellMenuItem.qml:9, LevelSlider.qml:23, ConnectivityRow.qml:53) — «палитра против явного цвета» в одном kit.
- Между Theme.qml и SessionStyle.qml дублирование (см. D22). ShellPalette не используется сеансом, хотя ровно для этого написан (SessionMenu.qml:5-12 повторяет его вручную, с меньшим набором ролей).

### 3.2. Что в design/ лежит правильно, что нет

| Файл | Оценка |
| --- | --- |
| design/Theme.qml, ShellPalette.qml | Правильно; расширить (см. 4.2). |
| design/CapsuleButton.qml | Правильно, но название по форме, а не роли; 5 литералов (11, 3, 24, 15, 11); других вариантов кнопки нет, поэтому WifiPage использует Controls.Button. Сделать Button с variant. |
| design/ControlBackground.qml | Правильно, но название вводит в заблуждение (это слой состояний). Объединить с BarButtonBackground, добавить selected/active/tone, радиус из токенов (сейчас 5 мест переопределяют radius: 7/8). |
| design/GlassSurface.qml/.frag | Правильно по смыслу. Недостатки: радиус зашит (Figma r16, :10-17 и .frag:17 «32.0»), зависимость от Quickshell (import Quickshell, Region) делает его неподключаемым в сеансе и plasmashell; тон и штрих берутся из materials.dock. |
| design/PopupSurface.qml | Правильно; нет варианта без размытия и выбора роли цвета (его переопределяют 3 раза: ShellMenu.qml:37, Spotlight.qml:325, DockPopup рисует своё). Жёсткая зависимость от NewUi.Material (C++). |
| design/ShellMenu*.qml | Правильно; добавить DynamicMenu/RadioMenu, обработку visible, standalone-режим пункта. Префикс Shell и префиксы Capsule/Glass/Popup дают непоследовательные имена. |
| design/TooltipBubble.qml | Правильно, но без логики задержки и позиционирования (она в трёх местах, D11). |
| modules/statusbar/StatusSymbol.qml | Принадлежит kit (иконки), сейчас Spotlight импортирует из-за него qs.modules.statusbar (spotlight/Spotlight.qml:7) — модуль зависит от соседнего окна. |
| modules/statusbar/LevelSlider.qml | Принадлежит kit (Slider). |
| modules/statusbar/StatusPopover.qml, StatusPopoverAnchor.qml | Принадлежат kit (Popover). Якорь — костыль под Qt Wayland, комментарий в StatusPopoverAnchor.qml:8 объясняет причину; должен быть спрятан внутри PopoverButton. |
| modules/statusbar/BarButtonBackground.qml | Принадлежит kit, слить с ControlBackground. |
| modules/statusbar/StatusButton.qml | Принадлежит kit как BarButton (общая кнопка панели: значок/символ/текст, selected). |
| modules/statusbar/ConnectivityRow.qml, локальный Tile в ControlCenter.qml:41-88 | Принадлежат kit как ListRow. |
| modules/statusbar/StatusIndicators.qml | Гибрид: рисует значки (kit Glyph) и сам является экраном-индикатором. Разделить: значки уходят в Glyph, остаётся тонкая сборка. |
| modules/notifications/NotificationSurface.qml | Это Surface с рамкой «hover/focus»: вариант kit Surface. |
| modules/statusbar/PopupFocus.qml | Не UI и не kit: поведение «вернуть фокус предыдущему окну», зависит от TaskService и NotificationService. Место — services/. |
| modules/statusbar/SystemStatus.qml | Синглтон служб (часы, раскладка, яркость, батарея, плеер, bluetooth) лежит среди UI-файлов окна; используется только внутри statusbar (9 файлов). Не kit; по смыслу место в services/ (низкий приоритет). |
| modules/dock/DockPopup.qml, TaskMenu.qml (фон), TaskPreview.qml | Содержат поверхности и карточки, которых в kit нет (см. D12, D13). |
| modules/dock/DockHold.qml, DockMetrics.qml, DockSeparator.* | Специфика дока, остаются в modules/dock. |

### 3.3. Чего не хватает
Label (роль, тон), SectionHeader, Glyph, Button/IconButton/CloseButton (варианты), Switch, TextField, Slider, ProgressBar (Track), ScrollView/ScrollBar, ListRow/Tile, Separator, Popover/PopoverButton/BarButton, Surface с материалами, Callout, Tooltip (с задержкой), DynamicMenu/RadioMenu, Dialog (подтверждение), ShellWindow, Motion-токены, токены размеров/отступов/радиусов/кольца фокуса, правило проверки литералов.

### 3.4. Прочее по структуре
- design/qmldir: все типы версии 1.0, Theme — singleton; Appearance.mjs не перечислен (импортируется по относительному пути) — нормально.
- Нет единого стиля импортов: modules/desktop/PlasmaMenu.qml:2 использует import "../../design", остальные — qs.design; внутри design/ часть файлов импортирует собственный модуль (CapsuleButton.qml:3, TooltipBubble.qml:3), часть — нет (ShellMenu.qml). Обе формы работают, но это шум.
- modules/ связаны между собой: spotlight → statusbar (Spotlight.qml:7), statusbar → notifications (ClockButton.qml:5, создаёт NotificationCenter). Типовые признаки того, что общая часть не вынесена.
- Проверки flake: qmlcachegen компилирует каждый файл по отдельности, не проверяя разрешение типов и имён (в моём qmllint без путей импорта не удалось получить осмысленный вывод; предположение: стоит добавить qmllint с путём импорта Quickshell — тогда опечатки в Theme.* и свойствах будут ловиться).

## 4. Целевая структура UI kit

### 4.1. Размещение и слои

Переименовывать design/ ради красоты не нужно: имя qs.design остаётся. Меняется содержимое и границы:

§§§
desktop/quickshell/
  design/                      qs.design — переносимый слой: только QtQuick, QtQuick.Controls.Basic, QtQuick.Shapes
    Appearance.mjs             данные; раздел "ui" отделён от нативных метрик (см. 4.2)
    Theme.qml                  singleton, типизированные группы токенов
    ShellPalette.qml           Palette из токенов (используется и сеансом)
    typography/ Label, SectionHeader
    controls/   Button, IconButton, BarButton, Highlight, ListRow, Switch, TextField, Slider, ProgressTrack, ScrollView, Separator
    icons/      Glyph (+ набор путей: общий для панели и сеанса)
    menus/      Menu (бывший ShellMenu), MenuItem, MenuSeparator, DynamicMenu, RadioMenu
    surfaces/   Surface, Callout, Tooltip, Popover, PopoverButton, ConfirmDialog
  design/shell/                qs.design.shell — слой, которому нужен Quickshell или NewUi.Material
    GlassSurface(+.frag), BlurRegion (общий генератор контура), ShellWindow, TooltipHost
  modules/                     только композиция и поведение окон; импорт QtQuick.Controls.* запрещён
  services/                    + PopupFocus, SystemStatus (перенос по желанию)
§§§

Правила:
1. Переносимый слой не импортирует Quickshell, NewUi.*, qs.services, qs.i18n. Подписи приходят от потребителя. Всё, что нужно размытию (PopupBlur), подключается через Loader из отдельного файла design/shell, чтобы Surface работал и в сеансе без плагина (предположение: типы из qmldir разрешаются лениво, поэтому неиспользуемый файл с недоступным импортом не мешает; проверить сборкой пакета сеанса).
2. Сеанс импортирует design/ целиком (копировать каталог, а не отдельные файлы: packages/sequoia-theme/default.nix:166-168). SessionStyle удаляется, SessionMenu = Menu, StatusIndicators больше не получает токены параметрами.
3. modules/ не содержат литералов цвета, радиуса, размера шрифта и начертания, длительностей и задержек; числовые отступы допустимы только 0 и значения Theme.space.* (см. правило проверки в 4.5).
4. Поведение (PopupFocus, TaskService, NotificationService) kit не знает. Взаимодействие через сигналы и свойства (например PopoverButton.opened/closed → потребитель вызывает popupFocus.remember()/restore()).

### 4.2. Токены (семантические роли)

Appearance.mjs остаётся единственным источником. Добавляется раздел ui (значения взяты из нынешних литералов, поэтому первый шаг не меняет внешний вид); существующие palette/materials не трогаются, поверх них Theme.qml публикует роли:

| Группа | Содержимое (имя → источник/значение) |
| --- | --- |
| color.text | primary (label), secondary, tertiary, placeholder, onAccent (selection.foreground), link |
| color.fill | hover, pressed (state.*), selectedAccent (selection.activeBackground), selectedNeutral (selection.inactiveBackground — сейчас используется без роли), accent, accentFill, track (control.track), sliderFill (новая роль, значение #FFFFFF вместо text.document), floatingControl, floatingInput |
| color.line | separator, border, strong, focusRing (accent) |
| material.* | glass, popover, menu, card, menuBar: каждая {role, tintOpacity, blurredAlpha, unblurredAlpha, stroke}; materials.dock.* переезжает в materials.glass.* (имя dock вводит в заблуждение) |
| type | family; шрифты как значения font: caption 11, supporting 12, body 13, bodyStrong 13 DemiBold, menu 13 Medium, title 14, heading 16, search 24, badge 10, barSymbol 20 (+ Qt.font() для каждой ступени, одна запись вместо трёх строк family/size/weight) |
| space | xxs 2, xs 4, s 6, m 8, l 12, xl 16 (значения 3/5/7/9/10/11 в modules: либо округлить к ближайшему и проверить снимком, либо оставить как компонентные токены) |
| radius | control 4, row 7, field 8, card 16, menu 8, popover 14, pill = height/2 (4/6/7/8/9 сегодня; 6 и 9 — кандидаты на слияние с 7 и 8) |
| size | barHeight 24, menuRow 22, control 24, tile 50, icon 16, iconLarge 28, popoverWidth {narrow 248, default 288, wide 320} |
| motion | instant 105, standard 160, slow 220, easing OutCubic, delay {tooltip 500, preview 650, hover 300}, reduce (флаг из настроек, 0 для всех длительностей) |
| focus | ring {width 1, color} — единое кольцо вместо четырёх видов |

Компонентные токены (радиус строки меню, 22, отступ 5, 194) остаются свойствами внутри компонента и именуются readonly property; литералы допустимы только в kit и только в одном месте на значение.

### 4.3. Компоненты и публичное API (кратко)

| Компонент | Заменяет | API |
| --- | --- | --- |
| Label | 38 Text/Label с font.family, 15 secondaryLabel | role: caption|supporting|body|strong|title|heading; tone: primary|secondary|tertiary|onAccent; textFormat PlainText по умолчанию; font и цвет из токенов |
| SectionHeader | D4 (9 копий) | text; Label role strong |
| Glyph | StatusSymbol, значки StatusIndicators, символы ‹ › × ✓ ⏮ ⏵ | name: string; size 16; color (по умолчанию tone); weight; уровни: level для wifi/battery |
| Button | CapsuleButton, WifiPage Button, ToolButton в ControlCenter, диалоги Fusion | variant: capsule|accent|plain|bar; text; icon (имя Glyph); round; size; fillWidth-ограничение (width ≤ контейнера) |
| IconButton, CloseButton | D10 | Button {round, icon}, accessibleName обязателен |
| BarButton | StatusButton, TrayItemButton-основа | symbol|imageSource|text; selected; signal tapped; Accessible |
| Highlight | ControlBackground, BarButtonBackground, фоны в StatusIndicators, SpotlightEntry | hovered, pressed, focused, selected, tone: neutral|accent|inactive; radius role |
| ListRow | ConnectivityRow, Tile, SoundDeviceList, сегмент Spotlight | title, subtitle, trailing (text|chevron|check|none), checked, selected, variant: row|tile, engaged; signal clicked |
| Switch, TextField, Slider, ProgressTrack, ScrollView, Separator | D8, D9, D18, D19 | Slider: value, to, step, title (бывший LevelSlider); ProgressTrack: value, indeterminate, fillTone; ScrollView: maxHeight, autoScroll, горизонтальная полоса отключена |
| Surface | PopupSurface, NotificationSurface, GlassSurface (границы), фон DockPopup, SessionMenu | material, radius role, blurred, outline: none|hover|focus |
| Callout | контур TooltipBubble и TaskMenu | tailX, tailEdge: top|bottom, radius; даёт заливку, обводку, маску блюра |
| Tooltip | TooltipBubble + таймеры D11 | target, text, description, delay (токен), placement, wrap; хост задаёт окно |
| Popover | StatusPopover | anchorItem, width role, maxContentHeight, scrollable, chrome (false для центра уведомлений), closePolicy и Escape встроены, регистрируется в реестре открытых popup |
| PopoverButton | D1: 7 копий | symbol|imageSource|text; popover: Popover; открыт: open (readonly); сигналы opened/closed; якорь создаёт сам и вычисляет x через mapToItem |
| Menu, MenuItem, MenuSeparator | ShellMenu* | как сейчас; MenuItem.standalone (highlighted сам), visible схлопывает высоту; Menu.model/adapter не нужны |
| DynamicMenu | D14 | model; adapter: isSeparator, isSubmenu, label, enabled, checkable, checked, shortcut, children, trigger |
| RadioMenu | ChoiceMenu, KeyboardLayoutMenu | labels, current, signal picked(index) |
| ConfirmDialog | StackTile.confirmEmpty (Fusion) | title, text, acceptText, rejectText, signal accepted |
| ShellWindow (design/shell) | D17 | PanelWindow + transparent + palette + font; namespace, layer как свойства |

### 4.4. Примеры «до/после» (псевдо-QML)

A. Кнопка с popover (D1; ~25 строк × 7 + 40 строк якорей):

§§§
// до: StatusBar.qml:72-76 и 139, VolumeButton.qml
StatusPopoverAnchor { id: volumeAnchor; x: indicators.x + fixedIndicators.x + volumeButton.x; button: volumeButton }
VolumeButton { id: volumeButton; popupAnchor: volumeAnchor }
StatusButton { required property Item popupAnchor; selected: sound.visible
    onClicked: selected ? sound.close() : sound.open()
    SoundPopover { id: sound; parent: button.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent } }
// после: StatusBar.qml — только VolumeButton {}; VolumeButton.qml:
PopoverButton {
    symbol: AudioService.volumeIcon; text: ...
    onOpened: popupFocus.remember(); onClosed: popupFocus.restore()
    popover: SoundPopover {}       // SoundPopover { Popover { width: Theme.size.popoverDefault; ... } }
    WheelHandler { ... }
}
§§§

B. Текст и заголовок (D4, D5; 38 строк font.family):

§§§
// до (WifiPage.qml:156-163, :173-181)
Text { Layout.fillWidth: true; text: I18n.strings.wifi; font.family: Theme.textFont
       font.pixelSize: Theme.metrics.type.body; font.bold: true; color: Theme.palette.text.label }
Text { Layout.fillWidth: true; visible: ...; text: page.statusMessage; font.family: Theme.textFont
       font.pixelSize: Theme.metrics.type.supporting; color: Theme.palette.text.secondaryLabel; wrapMode: Text.Wrap }
// после
SectionHeader { Layout.fillWidth: true; text: I18n.strings.wifi }
Label { Layout.fillWidth: true; visible: ...; text: page.statusMessage; role: Label.Supporting; tone: Label.Secondary; wrapMode: Text.Wrap }
§§§

C. Строка списка (D6; 64 + 47 + 40 строк → одна компонента):

§§§
// до: ConnectivityRow.qml целиком, ControlCenter.qml:41-88 (Tile), SoundDeviceList.qml:32-71
// после
ListRow { title: modelData.name; subtitle: detail; trailing: actionLabel; selected: connected; onClicked: page.pick(modelData) }
ListRow { variant: "tile"; title: I18n.strings.focusMode; subtitle: ...; engaged: NotificationService.quiet; onClicked: ... }
ListRow { title: AudioService.soundDeviceName(modelData); checkable: true; checked: current; onClicked: ... }
§§§

D. Динамическое меню (D14; 32 + 42 строки сборки в двух файлах):

§§§
// до: PlasmaMenu.qml:46-77 и ExportedMenu.qml:31-72 — Instantiator + slot.insert + createComponent(...) + Binding ×5
// после: kit DynamicMenu.qml владеет Instantiator и рекурсией; потребитель даёт адаптер
DynamicMenu {
    model: branch.actions
    adapter: QtObject {
        function isSeparator(e) { return presenter.separator(e) && !e.text }
        function label(e) { return branch.label(e.text) }
        function children(e) { return presenter.submenu(e) }
        function trigger(e) { e.trigger() }
    }
}
§§§

E. Токены вместо литералов (D5, D11, раздел 2):

§§§
radius: 7                                               // ConnectivityRow.qml:58, ControlCenter.qml:82, Spotlight.qml:233
radius: Theme.radius.row
Behavior on y { NumberAnimation { duration: autoHide.transitionDuration; easing.type: Easing.OutCubic } }   // StatusBar.qml:104, DockWindow.qml:126
Behavior on y { NumberAnimation { duration: Theme.motion.standard; easing.type: Theme.motion.easing } }
Timer { interval: 500 }                                 // TrayItemButton.qml:25
Timer { interval: Theme.motion.delay.tooltip }
§§§

### 4.5. Правило «модули не используют литералы» и как его проверять
Расширить desktop/checks/check-shell-resources.py (сейчас он знает только существование ключей, check-shell-resources.py:41-78): для modules/**/*.qml считать совпадения регулярных выражений radius:\s*[0-9], pixelSize:\s*[0-9], duration:\s*[0-9], interval:\s*[0-9], "#[0-9a-fA-F]{3,8}", Qt\.rgba, import QtQuick\.Controls(\.Fusion)?, и сравнивать с файлом базовых значений (ratchet: число может только уменьшаться). Когда база дойдёт до нуля — фиксируется запрет. Цвета уже на нуле, поэтому для них запрет можно включить сразу. Дополнительно: добавить qmllint (с путём импорта Quickshell и design/) — тогда типизированные токены ловят опечатки, а не regex.

## 5. План миграции по шагам (каждый шаг проверяется nix flake check; визуальные — снимком из ВМ `nix run .#plasma-preview`)

0. База. Добавить в check-shell-resources.py счётчик литералов и ratchet-файл; сейчас значения: радиус 15, pixelSize 11, duration/interval ≈15, импорт Fusion 3. Ничего не меняет в оболочке. Проверка: flake check.
1. Токены. Добавить в Appearance.mjs раздел ui и роли в Theme.qml (алиасы поверх существующих значений; старые ключи не трогать). Обновить regex в check-shell-resources.py на новые префиксы. Внешний вид не меняется. Проверка: flake check, diff снимков = 0.
2. Перемещения без изменения кода: StatusSymbol→Glyph, LevelSlider→Slider, StatusPopover(+Anchor)→Popover, BarButtonBackground+ControlBackground→Highlight, StatusButton→BarButton, ConnectivityRow→ListRow, PopupFocus→services/. Только git mv и правка import; убрать import qs.modules.statusbar из Spotlight. Проверка: flake check (qmlcachegen), ВМ: открыть все popover.
3. Типографика. Ввести Label/SectionHeader, заменить 38 мест font.family, привести заголовки к одному начертанию (изменение видно только в Wi-Fi/Bluetooth: Bold → DemiBold). Проверка: flake check, снимки Пункта управления.
4. Токены радиусов/движения/задержек: заменить 15 радиусов (6→row/…), длительности, 10 таймеров; kit-метрики (22, 24, 194…) вынести в компонентные readonly. Ratchet обновляется. Проверка: flake check; 6/9→7/8 заметны на 1 px — согласовать со владельцем.
5. Контролы. Button вариантами, Switch/TextField/ScrollView; заменить Controls.Button/ToolButton/Fusion (D19), убрать import Fusion (3 файла), ConfirmDialog. Это самый заметный визуально шаг. Проверка: flake check; снимки Wi-Fi, Пункт управления, диалог корзины.
6. PopoverButton. Заменить 7 кнопок и 8 якорей, убрать ручные x в StatusBar.qml:57-96, перенести closePolicy/Escape в Popover. Проверка: flake check; ВМ: двухмониторный сценарий из ROADMAP (открытие, закрытие повторным кликом, Escape, возврат фокуса).
7. Меню. Visible/height в MenuItem (удалить 11 строк), standalone-режим, DynamicMenu, RadioMenu; ExportedMenu/PlasmaMenu/KeyboardLayoutMenu/TaskMenu на адаптеры. Проверка: flake check; ВМ: меню приложения, меню рабочего стола (PlasmaMenu проверять в plasmashell отдельно — другой движок), меню дока.
8. Поверхности. Surface/Callout/BlurRegion; DockPopup, NotificationSurface, TaskMenu, Tooltip на них; единый контур блюра (GlassSurface и PopupBlur). Проверка: flake check; снимки дока, уведомлений, меню (углы).
9. Сеанс. Переносимый слой design/ копируется целиком в sequoiaArtwork; SessionStyle, SessionMenu, StatusIndicators-параметры удаляются; StatusIndicators собирается из Glyph. Проверка: flake check + сборка темы сеанса (nix build .#...sequoia-theme), проверка SDDM/блокировки в ВМ.
10. Закрепление. Запретить литералы (ratchet = 0), запретить импорт QtQuick.Controls в modules/, подключить qmllint в checks/default.nix.

Риски: шаги 3, 4, 5, 8 меняют внешний вид на 1–2 px и жирность; поэтому «обновление снимков» — часть шага. Шаг 9 зависит от того, что переносимый слой не тянет Quickshell (проверка шага: собрать пакет сеанса и открыть QML через qmlscene/greeter-ВМ).

## 6. Что сделано хорошо (не ломать)
- Один Appearance.mjs для Nix/QML/сеанса и проверка ключей в flake — удачная идея; чистая палитра по ролям NSColor; ноль цветовых литералов в modules/.
- ShellPalette как отображение токенов в Palette, без значений.
- ShellMenu/ShellMenuItem/PopupSurface — единая точка для меню панели, дока и рабочего стола (PlasmaMenu в plasmashell использует те же файлы).
- GlassSurface: общая маска и шейдер, отдаёт KWin контур размытия — тщательная работа; DockSeparator.frag и GlassSurface.frag вынесены в шейдеры, а сборка .qsb идёт скриптом quickshell-assets.sh с сохранением рабочего бинарника.
- TooltipBubble как общий компонент (используется в трёх местах), CapsuleButton и ControlBackground как зачаток kit; строки в I18n и проверка соответствия ключей.
- Разделение services/ (данные) и modules/ (UI) выдержано последовательно: UI-файлы почти не содержат логики подключения к D-Bus.
- Подход к нативным окнам: StatusIndicators написан без зависимости от qs.design и поэтому работает в экране сеанса — идею «одни значки на панели и в сеансе» стоит сохранить, реализовав через переносимый kit, а не копирование файла.

## 7. Топ-5 по важности
1. Общие UI-элементы лежат в modules/statusbar и копируются: PopoverButton/Popover/якоря (D1: 7 копий и 8 ручных x), ListRow (D6), SectionHeader/Label (D4/D5) — вынести в design/ (шаги 2, 3, 6).
2. Нет единого набора контролов: Basic, Fusion и необработанные Controls.* в одном интерфейсе (D19) — Button/Switch/TextField/ScrollView/ConfirmDialog в kit, запретить прямой импорт Controls в modules/.
3. ~250 литералов радиуса, шрифта, отступа, размера, длительности вместо токенов (раздел 2), шкала типографики из трёх ступеней, роли используются не по смыслу — расширить Theme семантическими группами и включить ratchet-проверку.
4. Четыре реализации динамического меню (D14) и три способа размытия/контура поверхностей (D12, D13) — DynamicMenu, Surface, Callout, общий BlurRegion.
5. design/ не переносим: сеанс копирует отдельные файлы, держит SessionStyle/SessionMenu и параметризованный StatusIndicators (D22), GlassSurface тянет Quickshell — сделать переносимый слой design/ и копировать его целиком.
