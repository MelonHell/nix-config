{
  lib,
  runCommand,
  python3Packages,
  ayugram-desktop,
  writeText,
}:

let
  inherit ((import ../../appearance.nix { inherit lib; }).scheme) desktop shell;
  inherit (desktop)
    windowBackground
    windowAlternateBackground
    windowText
    complementaryAlternateBackground
    headerBackground
    headerText
    buttonMutedText
    selectionBackground
    selectionText
    kvantumInputFocus
    error
    success
    ;
  accentText = desktop.kvantumSelectionBackground;
  canvasBackground = desktop.kvantumDarkShade;
  hover = desktop.viewAlternateBackground;
  pressed = desktop.complementaryBackground;
  mix =
    percent: background: foreground:
    "#"
    +
      lib.concatMapStrings
        (
          start:
          let
            channel = color: lib.fromHexString (builtins.substring start 2 color);
            value = (channel background * (100 - percent) + channel foreground * percent) / 100;
          in
          lib.fixedWidthString 2 "0" (lib.toHexString value)
        )
        [
          1
          3
          5
        ];
  outgoing = mix 25 windowAlternateBackground selectionBackground;
  selected = mix 68 windowAlternateBackground selectionBackground;
  mutedText = mix 20 desktop.viewMutedText windowText;
  activeHover = mix 8 selectionBackground windowText;
  activePressed = mix 12 selectionBackground canvasBackground;
  palette = {
    windowBg = windowBackground;
    windowFg = windowText;
    windowBgOver = hover;
    windowBgRipple = pressed;
    windowFgOver = windowText;
    windowSubTextFg = mutedText;
    windowSubTextFgOver = buttonMutedText;
    windowBoldFg = windowText;
    windowBoldFgOver = windowText;
    windowBgActive = selectionBackground;
    windowFgActive = selectionText;
    windowActiveTextFg = accentText;
    windowShadowFgFallback = windowBackground;

    activeButtonBg = selectionBackground;
    activeButtonBgOver = activeHover;
    activeButtonBgRipple = activePressed;
    activeButtonFg = selectionText;
    activeButtonFgOver = selectionText;
    activeButtonSecondaryFg = selectionText;
    activeLineFg = kvantumInputFocus;
    activeLineFgError = error;
    lightButtonBg = windowBackground;
    lightButtonBgOver = hover;
    lightButtonBgRipple = pressed;
    lightButtonFg = accentText;
    attentionButtonFg = error;
    attentionButtonFgOver = error;
    outlineButtonBgOver = hover;
    outlineButtonBgRipple = pressed;
    outlineButtonOutlineFg = kvantumInputFocus;
    menuBg = windowAlternateBackground;
    menuBgOver = hover;
    menuBgRipple = pressed;
    menuIconFg = buttonMutedText;
    menuIconFgOver = windowText;
    menuSubmenuArrowFg = headerText;
    menuFgDisabled = mutedText;
    menuSeparatorFg = complementaryAlternateBackground;
    placeholderFg = mutedText;
    placeholderFgActive = buttonMutedText;
    inputBorderFg = complementaryAlternateBackground;
    filterInputBorderFg = hover;
    filterInputInactiveBg = hover;
    checkboxFg = mutedText;
    sliderBgInactive = complementaryAlternateBackground;
    sliderBgActive = selectionBackground;
    tooltipBg = shell.tooltipBackground;
    tooltipFg = shell.tooltipText;
    tooltipBorderFg = shell.tooltipInnerStroke;
    titleBg = desktop.inactiveHeaderBackground;
    titleBgActive = headerBackground;
    titleButtonBgActive = headerBackground;
    titleButtonCloseBgActive = headerBackground;
    titleButtonBgOver = hover;
    titleButtonBgActiveOver = complementaryAlternateBackground;
    titleButtonFg = headerText;
    titleFg = headerText;
    titleFgActive = windowText;
    trayCounterBg = shell.badgeBackground;
    trayCounterFg = shell.badgeText;
    cancelIconFg = buttonMutedText;
    cancelIconFgOver = windowText;
    boxBg = windowBackground;
    boxTextFgGood = success;
    boxTextFgError = error;
    boxTitleFg = windowText;
    boxSearchBg = windowBackground;
    boxTitleAdditionalFg = mutedText;
    contactsBg = windowBackground;
    contactsBgOver = hover;
    contactsStatusFg = mutedText;
    contactsStatusFgOver = buttonMutedText;
    contactsStatusFgOnline = accentText;
    introTitleFg = windowText;
    introDescriptionFg = buttonMutedText;
    introErrorFg = error;

    dialogsNameFg = windowText;
    dialogsDateFg = mutedText;
    dialogsTextFg = buttonMutedText;
    dialogsTextFgService = accentText;
    dialogsDraftFg = error;
    dialogsVerifiedIconBg = accentText;
    dialogsVerifiedIconFg = windowBackground;
    dialogsSendingIconFg = mutedText;
    dialogsSentIconFg = accentText;
    dialogsUnreadBg = selectionBackground;
    dialogsUnreadBgMuted = complementaryAlternateBackground;
    dialogsUnreadFg = selectionText;
    dialogsBgOver = hover;
    dialogsOnlineBadgeFg = success;
    dialogsDateFgOver = buttonMutedText;
    dialogsTextFgOver = buttonMutedText;
    dialogsTextFgServiceOver = accentText;
    dialogsVerifiedIconBgOver = accentText;
    dialogsSentIconFgOver = accentText;
    dialogsUnreadBgOver = selectionBackground;
    dialogsUnreadBgMutedOver = complementaryAlternateBackground;
    dialogsBgActive = selectionBackground;
    dialogsDraftFgActive = selectionText;
    dialogsUnreadBgMutedActive = windowText;
    dialogsUnreadFgActive = activePressed;
    dialogsRippleBg = pressed;
    dialogsRippleBgActive = activePressed;
    searchedBarBg = windowAlternateBackground;
    searchedBarFg = buttonMutedText;
    topBarBg = headerBackground;
    emojiPanCategories = windowBackground;
    emojiPanHeaderFg = buttonMutedText;
    emojiPanHeaderBg = windowAlternateBackground;
    emojiIconFg = buttonMutedText;
    emojiIconFgActive = accentText;
    sideBarBg = canvasBackground;
    sideBarBgActive = hover;
    sideBarBgRipple = pressed;
    sideBarTextFg = buttonMutedText;
    sideBarTextFgActive = accentText;
    sideBarIconFg = buttonMutedText;
    sideBarIconFgActive = accentText;
    sideBarBadgeBg = selectionBackground;
    sideBarBadgeBgMuted = mutedText;

    historyTextOutFg = windowText;
    historyLinkInFg = accentText;
    historyLinkInFgSelected = selectionText;
    historyLinkOutFg = accentText;
    historyLinkOutFgSelected = selectionText;
    historyOutIconFg = accentText;
    historySendingOutIconFg = buttonMutedText;
    historySendingInIconFg = buttonMutedText;
    historyCallArrowInFg = accentText;
    historyUnreadBarBg = windowAlternateBackground;
    historyUnreadBarFg = windowText;
    msgInBg = windowAlternateBackground;
    msgOutBg = outgoing;
    msgInBgSelected = selected;
    msgOutBgSelected = selected;
    msgSelectOverlay = desktop.selectionAlternateBackground + "4c";
    msgStickerOverlay = desktop.selectionAlternateBackground + "7f";
    msgInServiceFg = accentText;
    msgOutServiceFg = accentText;
    msgInDateFg = buttonMutedText;
    msgOutDateFg = buttonMutedText;
    msgServiceBg = pressed + "d5";
    msgServiceBgSelected = selected;
    msgInReplyBarColor = accentText;
    msgOutReplyBarColor = accentText;
    msgInMonoFg = accentText;
    msgOutMonoFg = accentText;
    msgInMonoFgSelected = selectionText;
    msgOutMonoFgSelected = selectionText;
    msgFileThumbLinkOutFg = accentText;
    msgFileInBg = selectionBackground;
    msgFileInBgOver = activeHover;
    msgFileInBgSelected = selectionBackground;
    msgFileOutBg = selectionBackground;
    msgFileOutBgOver = activeHover;
    msgFileOutBgSelected = selectionBackground;
    historyToDownBg = windowAlternateBackground;
    historyToDownBgOver = hover;
    historyToDownBgRipple = pressed;
    historyToDownFg = buttonMutedText;
    historyComposeAreaBg = windowBackground;
    historySendIconFg = accentText;
    historySendIconFgOver = selectionText;
    historyPinnedBg = windowAlternateBackground;
    historyReplyIconFg = accentText;
    historyComposeButtonBgOver = hover;
    historyComposeButtonBgRipple = pressed;
  };
  colors = writeText "sequoia-telegram-colors.json" (builtins.toJSON palette);
in
runCommand "sequoia-telegram-theme"
  {
    nativeBuildInputs = [
      python3Packages.python
      python3Packages.pillow
    ];
  }
  ''
    mkdir -p "$out/share/themes"
    python3 ${./build-theme.py} \
      ${ayugram-desktop.unwrapped.src}/Telegram/Resources/night.tdesktop-theme \
      ${colors} '${canvasBackground}' "$out/share/themes/Sequoia.tdesktop-theme"
  ''
