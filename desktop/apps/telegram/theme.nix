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
  chatListBackground = windowAlternateBackground;
  railBackground = desktop.kvantumInactiveAlternateBase;
  searchBackground = desktop.complementaryBackground;
  accentText = desktop.kvantumSelectionBackground;
  selected = desktop.selectionAlternateBackground;
  mutedText = desktop.kvantumInactiveToolbarText;
  activeHover = desktop.kvantumLink;
  activePressed = selected;
  # Convert Qt #AARRGGBB to Telegram #RRGGBBAA.
  selectionOverlay =
    "#" + builtins.substring 3 6 shell.selection + builtins.substring 1 2 shell.selection;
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
    windowBgActive = accent;
    windowFgActive = selectionText;
    windowActiveTextFg = accentText;
    windowShadowFgFallback = canvasBackground;

    activeButtonBg = accent;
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
    placeholderFg = mutedText;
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
    dialogsUnreadBg = accent;
    dialogsUnreadBgMuted = complementaryAlternateBackground;
    dialogsUnreadFg = selectionText;
    dialogsBgOver = searchBackground;
    dialogsOnlineBadgeFg = success;
    dialogsDateFgOver = buttonMutedText;
    dialogsTextFgOver = buttonMutedText;
    dialogsTextFgServiceOver = accentText;
    dialogsVerifiedIconBgOver = accentText;
    dialogsSentIconFgOver = accentText;
    dialogsUnreadBgOver = accent;
    dialogsUnreadBgMutedOver = complementaryAlternateBackground;
    dialogsBgActive = accent;
    dialogsDateFgActive = selectionText;
    dialogsTextFgActive = selectionText;
    dialogsDraftFgActive = selectionText;
    dialogsUnreadBgMutedActive = windowText;
    dialogsUnreadFgActive = accent;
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
    sideBarBadgeBg = accent;
    sideBarBadgeBgMuted = complementaryAlternateBackground;

    profileStatusFgOver = mutedText;
    profileAdminStartFg = accentText;
    historyTextOutFg = selectionText;
    historyLinkInFg = accentText;
    historyLinkInFgSelected = selectionText;
    historyLinkOutFg = selectionText;
    historyLinkOutFgSelected = selectionText;
    historyOutIconFg = selectionText;
    historySendingOutIconFg = selectionText;
    historySendingInIconFg = buttonMutedText;
    historyCallArrowInFg = accentText;
    historyUnreadBarBg = windowAlternateBackground;
    historyUnreadBarFg = windowText;
    msgInBg = desktop.kvantumMidShade;
    msgOutBg = accent;
    msgInBgSelected = selected;
    msgOutBgSelected = selected;
    msgSelectOverlay = selectionOverlay;
    msgStickerOverlay = selectionOverlay;
    msgInServiceFg = accentText;
    msgOutServiceFg = selectionText;
    msgInDateFg = buttonMutedText;
    msgOutDateFg = selectionText;
    msgServiceBg = pressed;
    msgServiceBgSelected = selected;
    msgInReplyBarColor = accentText;
    msgOutReplyBarColor = selectionText;
    msgInMonoFg = accentText;
    msgOutMonoFg = selectionText;
    msgInMonoFgSelected = selectionText;
    msgOutMonoFgSelected = selectionText;
    msgFileThumbLinkOutFg = selectionText;
    msgFileInBg = accent;
    msgFileInBgOver = activeHover;
    msgFileInBgSelected = accent;
    msgFileOutBg = accent;
    msgFileOutBgOver = activeHover;
    msgFileOutBgSelected = accent;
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
