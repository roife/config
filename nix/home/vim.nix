{ lib, pkgs, ... }:
{
  programs.vim = {
    enable = true;
    packageConfigurable = pkgs.vim;
    # Home Manager otherwise adds vim-sensible even when plugins = [ ].
    plugins = lib.mkForce [ ];

    extraConfig = builtins.readFile ./vimrc;
  };
}
