{ lib, pkgs, graphical, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
  englishInput =
    if isDarwin then "${lib.getExe pkgs.macism} com.apple.keylayout.ABC"
    else "${pkgs.fcitx5}/bin/fcitx5-remote --check -c";
in
{
  home.sessionPath = [ "$HOME/.local/bin" ];

  xdg.configFile."fish/conf.d/input-source.fish" = lib.mkIf graphical {
    text = ''
      status is-interactive; or return
      if set -q SSH_CONNECTION; or set -q SSH_TTY
        return
      end
      ${lib.optionalString isLinux ''
        if not set -q DISPLAY; and not set -q WAYLAND_DISPLAY
          return
        end
      ''}
      # Reset only on focus, so a manual switch to Chinese lasts until focus changes.
      function __fish_english_on_focus --on-event fish_focus_in
        ${englishInput} >/dev/null 2>&1
      end

      # Enable reports while fish reads input; leave child programs in control of theirs.
      function __fish_enable_focus_reporting --on-event fish_prompt
        printf '\e[?1004h'
      end
      function __fish_disable_focus_reporting --on-event fish_preexec --on-event fish_exit
        printf '\e[?1004l'
      end
    '';
  };

  programs.fzf.enable = true;
  programs.fish = {
    enable = true;
    plugins = map (name: {
      inherit name;
      src = pkgs.fishPlugins.${name}.src;
    }) [ "plugin-git" "z" "autopair" "bass" ];

    shellAbbrs = {
      l = "ll -a";
      la = "ll -a";
      rm = "rm -i";
      codex = "codex --disable apps --disable plugins";
    };

    shellInit = ''
      # Nix profile PATH, certificate bundle and other environment.
      if test -f /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
        source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
      else if test -f "$HOME/.nix-profile/etc/profile.d/nix.fish"
        source "$HOME/.nix-profile/etc/profile.d/nix.fish"
      end
      fish_add_path --path "$HOME/.local/bin"
    '';

    functions = {
      fish_greeting = "";
      fish_prompt = {
        description = "Show login context and working directory";
        body = ''
          set -l last_status $status

          if set -q SSH_CONNECTION; or set -q SUDO_USER; or fish_is_root_user
              set_color cyan
              printf '%s@%s ' "$USER" (prompt_hostname)
          end

          set_color (test $last_status -eq 0; and echo green; or echo red)
          printf '%s ' (prompt_pwd --dir-length=0)
          set_color normal
        '';
      };
      e = {
        wraps = "emacsclient";
        description = "Open files in Emacs";
        body = ''
          set -q argv[1]; or set argv .
          command emacsclient -t $argv
        '';
      };
      ec = {
        wraps = "emacsclient";
        description = "Open files in a new Emacs frame";
        body = ''
          set -q argv[1]; or set argv .
          command emacsclient -c $argv
        '';
      };
    };
  };
}
