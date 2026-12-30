{ inputs, lib, pkgs, graphical, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
  hasRexApp = isDarwin && graphical;
in
{
  imports = [ inputs.rex.homeManagerModules.default ];

  programs.rex = {
    enable = true;
    # On macOS, the Homebrew `rex-app` cask already bundles Rex.app, the `rex`
    # CLI, and shell completions; only install the Nix package without it.
    package = lib.mkIf hasRexApp null;
    # ~/.ssh/config is managed outside Home Manager (see git.nix); silence the
    # missing-programs.ssh warning. Run `rex terminfo setup` to add the guard.
    sshGuard = false;
  };

  # Personal Rex server as a systemd user service (Linux only; on macOS the
  # Rex app runs the server).
  services.rex.enable = isLinux;

  # Keep Rex's server binary directory ahead of Nix/Homebrew PATH entries inside
  # Rex terminals.
  programs.fish.interactiveShellInit = lib.mkAfter ''
    if set -q REX_BIN_DIR
      fish_add_path --path --prepend --move $REX_BIN_DIR
    end
  '';
}
