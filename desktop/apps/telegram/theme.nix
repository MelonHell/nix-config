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
    accent
    selectionText
    kvantumInputFocus
    error
    success
    ;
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
  # The reference passes a warm wallpaper tint through the chat list and rail.
  chatListBackground = mix 45 windowBackground "#423641";
  railBackground = mix 63 canvasBackground chatListBackground;
  searchBackground = mix 30 chatListBackground complementaryAlternateBackground;
  # The full accent works for glyphs. A darker fill keeps white text legible.
  accentFill = mix 79 canvasBackground accent;
  accentText = mix 40 accent selectionText;
  accentSecondaryText = mix 10 selectionText accent;
  selected = mix 65 canvasBackground accent;
  mutedText = mix 20 desktop.viewMutedText windowText;
  activeHover = mix 85 canvasBackground accent;
  activePressed = mix 70 canvasBackground accent;
  palette = {
    windowBg = canvasBackground;
    windowFg = windowText;
    windowBgOver = hover;
    windowBgRipple = pressed;
    windowFgOver = windowText;
    windowSubTextFg = mutedText;
    windowSubTextFgOver = buttonMutedText;
    windowBoldFg = windowText;
    windowBoldFgOver = windowText;
    windowBgActive = accentFill;
    windowFgActive = selectionText;
    windowActiveTextFg = accentText;
    windowShadowFgFallback = canvasBackground;

    activeButtonBg = accentFill;
    activeButtonBgOver = activeHover;
    activeButtonBgRipple = activePressed;
    activeButtonFg = selectionText;
    activeButtonFgOver = selectionText;
    activeButtonSecondaryFg = selectionText;
    activeLineFg = accent;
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
    placeholderFg = mix 30 desktop.viewMutedText windowText;
    placeholderFgActive = buttonMutedText;
    inputBorderFg = complementaryAlternateBackground;
    filterInputBorderFg = searchBackground;
    filterInputInactiveBg = searchBackground;
    filterInputActiveBg = searchBackground;
    checkboxFg = mutedText;
    sliderBgInactive = complementaryAlternateBackground;
    sliderBgActive = accent;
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
    contactsBg = canvasBackground;
    contactsBgOver = hover;
    contactsStatusFg = mutedText;
    contactsStatusFgOver = buttonMutedText;
    contactsStatusFgOnline = accentText;
    introTitleFg = windowText;
    introDescriptionFg = buttonMutedText;
    introErrorFg = error;

    dialogsBg = chatListBackground;
    dialogsNameFg = windowText;
    dialogsDateFg = mutedText;
    dialogsTextFg = buttonMutedText;
    dialogsTextFgService = accentText;
    dialogsDraftFg = error;
    dialogsVerifiedIconBg = accentText;
    dialogsVerifiedIconFg = chatListBackground;
    dialogsSendingIconFg = mutedText;
    dialogsSentIconFg = accentText;
    dialogsUnreadBg = accentFill;
    dialogsUnreadBgMuted = complementaryAlternateBackground;
    dialogsUnreadFg = selectionText;
    dialogsBgOver = searchBackground;
    dialogsOnlineBadgeFg = success;
    dialogsDateFgOver = buttonMutedText;
    dialogsTextFgOver = buttonMutedText;
    dialogsTextFgServiceOver = accentText;
    dialogsVerifiedIconBgOver = accentText;
    dialogsSentIconFgOver = accentText;
    dialogsUnreadBgOver = accentFill;
    dialogsUnreadBgMutedOver = complementaryAlternateBackground;
    dialogsBgActive = accentFill;
    dialogsDateFgActive = accentSecondaryText;
    dialogsTextFgActive = accentSecondaryText;
    dialogsDraftFgActive = selectionText;
    dialogsUnreadBgMutedActive = windowText;
    dialogsUnreadFgActive = activePressed;
    dialogsRippleBg = searchBackground;
    dialogsRippleBgActive = activePressed;
    searchedBarBg = searchBackground;
    searchedBarFg = buttonMutedText;
    topBarBg = desktop.viewAlternateBackground;
    emojiPanCategories = windowBackground;
    emojiPanHeaderFg = buttonMutedText;
    emojiPanHeaderBg = windowAlternateBackground;
    emojiIconFg = buttonMutedText;
    emojiIconFgActive = accentText;
    sideBarBg = railBackground;
    sideBarBgActive = searchBackground;
    sideBarBgRipple = searchBackground;
    sideBarTextFg = buttonMutedText;
    sideBarTextFgActive = accentText;
    sideBarIconFg = buttonMutedText;
    sideBarIconFgActive = accentText;
    sideBarBadgeBg = accentFill;
    sideBarBadgeBgMuted = complementaryAlternateBackground;

    profileStatusFgOver = mutedText;
    profileAdminStartFg = accentText;
    historyTextOutFg = selectionText;
    historyLinkInFg = accentText;
    historyLinkInFgSelected = selectionText;
    historyLinkOutFg = selectionText;
    historyLinkOutFgSelected = selectionText;
    historyOutIconFg = accentSecondaryText;
    historySendingOutIconFg = accentSecondaryText;
    historySendingInIconFg = buttonMutedText;
    historyCallArrowInFg = accentText;
    historyUnreadBarBg = windowAlternateBackground;
    historyUnreadBarFg = windowText;
    msgInBg = desktop.kvantumMidShade;
    msgOutBg = accentFill;
    msgInBgSelected = selected;
    msgOutBgSelected = selected;
    msgSelectOverlay = desktop.selectionAlternateBackground + "4c";
    msgStickerOverlay = desktop.selectionAlternateBackground + "7f";
    msgInServiceFg = accentText;
    msgOutServiceFg = accentSecondaryText;
    msgInDateFg = buttonMutedText;
    msgOutDateFg = accentSecondaryText;
    msgServiceBg = pressed + "d5";
    msgServiceBgSelected = selected;
    msgInReplyBarColor = accentText;
    msgOutReplyBarColor = accentSecondaryText;
    msgInMonoFg = accentText;
    msgOutMonoFg = accentSecondaryText;
    msgInMonoFgSelected = selectionText;
    msgOutMonoFgSelected = selectionText;
    msgFileThumbLinkOutFg = selectionText;
    msgFileInBg = accentFill;
    msgFileInBgOver = activeHover;
    msgFileInBgSelected = accentFill;
    msgFileOutBg = accentFill;
    msgFileOutBgOver = activeHover;
    msgFileOutBgSelected = accentFill;
    historyToDownBg = windowAlternateBackground;
    historyToDownBgOver = hover;
    historyToDownBgRipple = pressed;
    historyToDownFg = buttonMutedText;
    historyComposeAreaBg = canvasBackground;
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
