{ lib, pkgs, graphical, ... }:
lib.mkIf graphical {
  home.packages = [ (pkgs.darktable.override { withAi = true; }) ];

  xdg.configFile = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    "darktable/darktablerc-common" = {
      force = true;
      text = ''
        font_size=10.0
        ui/show_welcome_screen=FALSE
        ui_last/gui_language=zh_CN
      '';
    };
  };
}
