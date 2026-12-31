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
    # On macOS, the Homebrew `rex-app` cask already bundles Rex.app, the `rex`
    # CLI, and shell completions; only install the Nix package without it.
    package = lib.mkIf hasRexApp null;
    # ~/.ssh/config is managed outside Home Manager (see git.nix); silence the
    # missing-programs.ssh warning. Run `rex terminfo setup` to add the guard.
    sshGuard = false;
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
    "Workspace.lightThemeID" = "buttercream-diner";
    "Workspace.lightUsesExtendedThemePalette" = true;
    "Workspace.listSearchVimMotions" = false;
    "Workspace.paneDensity" = "compact";
    "Workspace.paneHeaderVisibility" = "onHover";
    "Workspace.showsPaneHeaders" = false;
    "Workspace.sidebarCollapsed" = false;
    "Workspace.sidebarPosition" = "right";
    "Workspace.smoothResizeEnabled" = true;
    "Workspace.tabBarEdge" = "top";
    "Workspace.tabIconTintMode" = "off";
    "Workspace.tabStyle" = "horizontal";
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
    "Workspace.terminalImproveTextContrast" = true;
    "Workspace.terminalSelectionRoundedCorners" = false;
    "Workspace.terminalSmoothCursorMovement" = true;
    "Workspace.terminalSmoothScrolling" = true;
    "Workspace.terminalUseThemePalette" = false;
    "Workspace.terminalUsesDisplayP3" = true;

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
  programs.fish.interactiveShellInit = lib.mkAfter ''
    if set -q REX_BIN_DIR
      fish_add_path --path --prepend --move $REX_BIN_DIR
    end
  '';
}
