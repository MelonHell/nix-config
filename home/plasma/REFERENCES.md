# Референсы оболочки Plasma

Собираем оболочку по компонентам. Исходники выбранных компонентов храним и дорабатываем в репозитории.

## Референсы дизайна

- Скриншоты macOS Sequoia для изучения светлого и тёмного оформления, акцентных цветов и системных настроек. [macOS 15 Sequoia — 512 Pixels](https://512pixels.net/projects/aqua-screenshot-library/macos-15-sequoia/)
- Референс macOS Sequoia в Figma Community. [macOS Sequoia — Figma](https://www.figma.com/community/file/1489267574402388010/macos-sequoia)

## Готовые сборки оболочки

- Оболочка для Plasma в стиле macOS Tahoe. Примеры дока, глобального меню, центра управления и эффекта Liquid Glass. [macos-tahoe-liquid-kde](https://github.com/lestercorderomurillo/macos-tahoe-liquid-kde)
- Док, меню приложений и верхняя панель для Plasma 6 на Wayland. [Aurora](https://github.com/azateser/aurora)
- Оболочка на Quickshell для Hyprland. Примеры дока, верхней панели, экрана блокировки и шейдеров Liquid Glass. [MacShell](https://github.com/0-ss/MacShell)
- Lerp Mac — оболочка на Quickshell для Hyprland. Её док развивает MacShell. Закреплённые и запущенные приложения общие для экранов, а миниатюры окон подбираются для рабочего пространства каждого монитора. [Проект](https://github.com/thelerp/mac) · [Модель дока](https://github.com/thelerp/mac/blob/ec0aee2dc6b5379a14a4a96ea05fc56d74a892a7/config/quickshell/Mac/Dock.qml#L883-L975)
  - Для нашего дока стоит посмотреть, как заранее выделить место под увеличение иконок при наведении с учётом дробного масштаба экрана и как раскрывать «Загрузки» веером с миниатюрами изображений. [Расчёт размеров](https://github.com/thelerp/mac/blob/ec0aee2dc6b5379a14a4a96ea05fc56d74a892a7/config/quickshell/Mac/components/DockViewMetrics.qml) · [Веер папки](https://github.com/thelerp/mac/blob/ec0aee2dc6b5379a14a4a96ea05fc56d74a892a7/config/quickshell/Mac/components/DockFolderStack.qml)
- Оболочка для Plasma с верхней панелью, доком, меню приложений, глобальным поиском и центром уведомлений. [NextKde](https://github.com/NextKde/NextKde)

## Темы

- Оформление Plasma в стиле macOS Big Sur. В репозитории есть рамки окон Aurorae, цветовые схемы Plasma и стили Kvantum. [WhiteSur-kde](https://github.com/vinceliuice/WhiteSur-kde)
- Набор иконок для приложений и рабочего стола в стиле macOS Big Sur. [WhiteSur-icon-theme](https://github.com/vinceliuice/WhiteSur-icon-theme)
- Тема курсоров для Linux с исходниками SVG. [WhiteSur-cursors](https://github.com/vinceliuice/WhiteSur-cursors)
