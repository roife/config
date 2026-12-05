{ lib, pkgs, ... }:
{
  home.packages = with pkgs; [
    rustup
    pest-ide-tools
  ];
}
