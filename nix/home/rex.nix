{ config, inputs, lib, pkgs, graphical, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
  hasRexApp = isDarwin && graphical;
in
{
  imports = [ inputs.rex.homeManagerModules.default ];

  programs.rex = {
    enable = true;
    config = lib.mkIf hasRexApp ''
      rex.bind("cmd+k", "com.superlogical.terminal.clear")
      rex.bind("shift+cmd+k", "session.switch")
    '';
    # Homebrew supplies the GUI and CLI on macOS. Keep only the data files
    # the Rex module needs for terminfo and the SSH fallback.
    package = lib.mkIf hasRexApp (pkgs.buildEnv {
      name = "rex-terminal-data";
      paths = [ inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex ];
      pathsToLink = [ "/share/terminfo" "/share/rex/ssh_config.d" ];
    });
    terminfo = true;
    sshGuard = true;
  };

  # The Rex module prepends its guards. Keep private hosts outside the store.
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = lib.mkAfter [ "~/.ssh/config.local" ];
  };

  # Adopt an existing init.lua when its contents already match the Nix declaration.
  home.activation.adoptRexConfig = lib.mkIf hasRexApp (
    lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] (
      lib.hm.generators.mkImpureConfigCleanup {
        file = config.xdg.configFile."rex/init.lua";
      }
    )
  );

  targets.darwin.defaults."com.superlogical.rex" = lib.mkIf hasRexApp {
    SUAutomaticallyUpdate = true;
    SUEnableAutomaticChecks = true;

    "Workspace.activityGrouping" = "priority";
    "Workspace.animationStyle" = "off";
    "Workspace.cursorShader" = "warp";
    "Workspace.cursorShadersEnabled" = true;
    "Workspace.darkThemeID" = "cathode-amber";
    "Workspace.interfaceStyle" = "useTheme";
    "Workspace.launchKeyboardLayoutID" = "com.apple.keylayout.ABC";
    "Workspace.lightThemeID" = "buttercream-diner";
    "Workspace.lightUsesExtendedThemePalette" = true;
    "Workspace.listSearchVimMotions" = false;
    "Workspace.paneDensity" = "compact";
    "Workspace.paneHeaderVisibility" = "onHover";
    "Workspace.shellIconTheme" = "themed";
    "Workspace.showsActivePaneBorder" = false;
    "Workspace.showsPaneHeaders" = false;
    "Workspace.sidebarCollapsed" = false;
    "Workspace.sidebarPosition" = "right";
    "Workspace.sidebarShowsActivity" = false;
    "Workspace.smoothResizeEnabled" = true;
    "Workspace.tabBarEdge" = "top";
    "Workspace.tabIconColorMode" = "always";
    "Workspace.tabIconCount" = 2;
    "Workspace.tabIconTintMode" = "off";
    "Workspace.tabStyle" = "horizontal";
    "Workspace.tabsFillAvailableSpace" = false;
    "Workspace.terminalAllowsLigatures" = true;
    "Workspace.terminalBoldBrightColors" = "off";
    "Workspace.terminalCopyAnimation" = true;
    "Workspace.terminalCopyOnSelect" = false;
    "Workspace.terminalCursorBlinkIntervalMilliseconds" = 500;
    "Workspace.terminalCursorBlinkUsesCustomInterval" = false;
    "Workspace.terminalCursorRounded" = false;
    "Workspace.terminalCursorStyle" = "bar";
    "Workspace.terminalCursorStyleForced" = false;
    "Workspace.terminalCursorThickness" = 1.5;
    "Workspace.terminalFontName" = "Sarasa Term SC";
    "Workspace.terminalFontPointSize" = 15.0;
    "Workspace.terminalImproveTextContrast" = false;
    "Workspace.terminalOptionKeyBehavior" = "actsAsAlt";
    "Workspace.terminalPaddingColor" = "background";
    "Workspace.terminalPaddingX" = 4.0;
    "Workspace.terminalPaddingY" = 0.0;
    "Workspace.terminalSelectionRoundedCorners" = false;
    "Workspace.terminalSmoothCursorMovement" = true;
    "Workspace.terminalSmoothScrolling" = true;
    "Workspace.terminalUseThemePalette" = false;
    "Workspace.terminalUsesDisplayP3" = false;
    "Workspace.toolbarBehavior" = "alwaysShow";

    "rex.agents.names-sessions" = true;
    "rex.server.automatic-restart-enabled" = true;
    "rex.server.block-plugin-reload-enabled" = false;
    "rex.server.run-mode" = "bundled";
    "rex.server.tailnet-enabled" = true;
    "rex.server.web-client-origin-patterns" = [ ];
  };

  # Personal Rex server as a systemd user service (Linux only; on macOS the
  # Rex app runs the server).
  services.rex.enable = isLinux;

  # Keep Rex's server binary directory ahead of Nix/Homebrew PATH entries inside
  # Rex terminals.
  programs.zsh.initContent = lib.mkAfter ''
    if [[ -n $REX_BIN_DIR ]]; then
      path=("$REX_BIN_DIR" $path)
    fi
  '';
}
