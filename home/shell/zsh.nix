{ pkgs, ... }:

{
  home.packages = with pkgs; [
    bat
    sshfs
    zsh-completions
  ];

  xdg.configFile."shell".source = ./scripts;

  programs.nix-your-shell.enable = true;

  programs.zsh = {
    enable = true;
    autosuggestion = {
      enable = true;
      strategy = [ "history" ];
    };
    syntaxHighlighting.enable = true;
    autocd = true;
    history = {
      size = 100000;
      save = 100000;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };

    initContent = ''
      bindkey -e

      for file in "''${XDG_CONFIG_HOME:-$HOME/.config}"/shell/*.sh(N); do
        source "$file"
      done
    ''
    + builtins.readFile ./zshrc;
  };
}
