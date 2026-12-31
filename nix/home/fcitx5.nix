{ config, pkgs, ... }:
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      addons = [ pkgs.fcitx5-rime ];
      waylandFrontend = true;
      systemd.enable = false; # KWin starts Fcitx with the Wayland input method socket.
      settings.inputMethod = {
        GroupOrder."0" = "Default";
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "rime";
        };
        "Groups/0/Items/0".Name = "keyboard-us";
        "Groups/0/Items/1".Name = "rime";
      };
    };
  };

  programs.plasma.configFile.kwinrc.Wayland.InputMethod = "${config.i18n.inputMethod.package}/share/applications/org.fcitx.Fcitx5.desktop";

  # Keep the rest of the Fcitx configuration writable.
  xdg.configFile.fcitx5.recursive = true;
  xdg.dataFile."fcitx5/rime" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.xdg.dataHome}/rime";
  };
}
