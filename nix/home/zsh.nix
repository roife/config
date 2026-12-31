{
  config,
  lib,
  pkgs,
  graphical,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  englishInput =
    if isDarwin then "/opt/homebrew/bin/im-select com.apple.keylayout.ABC"
    else "${pkgs.fcitx5}/bin/fcitx5-remote --check -c";
  displayCheck = lib.optionalString (!isDarwin) " && ( -n $DISPLAY || -n $WAYLAND_DISPLAY )";
  nixInit = ''
    if [[ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
      source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
    elif [[ -r ~/.nix-profile/etc/profile.d/nix.sh ]]; then
      source ~/.nix-profile/etc/profile.d/nix.sh
    fi
  '';
in
{
  programs.fzf.enable = true;
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    historySubstringSearch = {
      enable = true;
      searchUpKey = [ "^[[A" "^[OA" ];
      searchDownKey = [ "^[[B" "^[OB" ];
    };
    history = {
      path = "${config.home.homeDirectory}/.zsh_history";
      size = 50000;
      append = true;
      share = false;
      extended = true;
      expireDuplicatesFirst = true;
      findNoDups = true;
    };
    setOptions = [
      "AUTO_CD"
      "AUTO_PUSHD"
      "PUSHD_IGNORE_DUPS"
      "PUSHD_SILENT"
      "INC_APPEND_HISTORY"
      "HIST_REDUCE_BLANKS"
      "HIST_VERIFY"
    ];

    shellAliases = {
      l = if isDarwin then "ls -laGh" else "ls -lah --color=auto";
      rm = "rm -i";
      codex = "codex --disable apps --disable plugins";
    };

    # Login shells must initialize Nix after macOS runs path_helper.
    envExtra = lib.mkBefore ''
      if [[ ! -o login ]]; then
        ${nixInit}
      fi
    '';
    profileExtra = nixInit;

    initContent = ''
      path=("$HOME/.local/bin" "$HOME/.nix-profile/bin" $path)

      zstyle ':completion:*' sort false
      zstyle ':completion:*' menu select
      zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' 'l:|=* r:|=*'
      [[ -n $LS_COLORS ]] && zstyle ':completion:*' list-colors "''${(@s.:.)LS_COLORS}"

      # Stop at path and filename separators when moving by word.
      WORDCHARS=''${WORDCHARS//[\/.-]/}

      PROMPT='%(?.%F{green}.%F{red})%~%f '
      if [[ -n $SSH_CONNECTION || -n $SUDO_USER || $EUID == 0 ]]; then
        PROMPT="%F{cyan}%n@%m%f $PROMPT"
      fi

      ZSHZ_DATA="$XDG_DATA_HOME/z/data"
      source ${pkgs.zsh-z}/share/zsh-z/zsh-z.plugin.zsh

      source ${pkgs.oh-my-zsh}/share/oh-my-zsh/lib/git.zsh
      source ${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins/git/git.plugin.zsh

      source ${pkgs.zsh-autopair}/share/zsh/zsh-autopair/autopair.zsh
    '' + lib.optionalString graphical ''
      # Reset on startup and focus only. Leave child programs in control of focus reporting.
      if [[ -t 0 && -z $ZSH_EXECUTION_STRING && -z $SSH_CONNECTION && -z $SSH_TTY${displayCheck} ]]; then
        autoload -Uz add-zle-hook-widget
        _english_input() { ${englishInput} >/dev/null 2>&1 || true; }
        _english_input
        _focus_start() { printf '\e[?1004h'; }
        _focus_end() { printf '\e[?1004l'; }
        _focus_out() { :; }
        add-zle-hook-widget line-init _focus_start
        add-zle-hook-widget line-finish _focus_end
        zle -N _english_input
        zle -N _focus_out
        bindkey '^[[I' _english_input
        bindkey '^[[O' _focus_out
      fi
    '';
  };
}
