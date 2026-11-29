{ config, pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    history.size = 10000;
    history.path = "$HOME/.zsh_history";
    history.ignoreAllDups = true;

    initContent = builtins.readFile ./zsh-init.sh;

    shellAliases = {
      edit = "sudo -E nvim -n";
      gitavail = "ssh-add $HOME/Documents/Важное/recovery_keys/GitHub/github_remote_keys/key";
      update = "/home/evert/nixos-configuration/deploy.sh";
      stop = "shutdown now";
      edconf = "sudo -E nvim /home/evert/nixos-configuration/configuration.nix";
      out = "loginctl terminate-user evert";
      ls = "eza --icons --group-directories-first";
      ll = "eza -la --icons --group-directories-first";
      lt = "eza --tree --level=2 --icons --group-directories-first";
      cat = "bat --paging=never";
    };

    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
      ];
      theme = "robbyrussell";
    };
  };

  home.packages = with pkgs; [
    eza
    bat
    delta
  ];

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  home.sessionVariables = {
    hypr = "/home/evert/nixos-configuration/config/sessions/hyprland/";
    programs = "/home/evert/nixos-configuration/config/programs";
    GIT_PAGER = "delta";
  };

}
