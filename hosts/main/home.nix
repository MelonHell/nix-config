{
  home.stateVersion = "26.05";

  programs.plasma.window-rules = [
    {
      # The shadow provides padding for the outer outline.
      description = "ChatGPT window shadow";
      match = {
        window-class = {
          value = "chatgpt";
          match-whole = false;
        };
        window-types = [ "normal" ];
      };
      apply.decorationpolicy = {
        value = "shadow";
        apply = "force";
      };
    }
  ];
}
