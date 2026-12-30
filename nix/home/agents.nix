{ config, lib, pkgs, graphical, ... }:
let
  jsonFormat = pkgs.formats.json { };

  # Portable Antigravity Hub preferences merged into ~/.gemini/config/config.json;
  # machine-specific state (remoteControlHostname, sidecars, grants) stays intact.
  antigravityHubConfig = {
    plugins.swarm.enabled = true;
    userSettings = {
      autoExecutionPolicy = "CASCADE_COMMANDS_AUTO_EXECUTION_EAGER";
      contextUsageIndicatorEnabled = true;
      conversationWidth = "CONVERSATION_WIDTH_WIDE";
      customThemeSeedsDark = {
        background = "#141617";
        codeForegroundOverride = "#a9b665";
        foregroundOverride = "#d4be98";
        preset = "Gruvbox Material";
        primary = "#e78a4e";
        primaryForegroundOverride = "#141617";
      };
      customThemeSeedsLight = {
        background = "#f9f5d7";
        foregroundOverride = "#4f3829";
        preset = "Gruvbox Material";
        primary = "#c35e0a";
      };
      enableTerminalSandbox = false;
      fontSize = 16;
      nonWorkspaceFileAccessPolicy = "AGENT_SETTING_POLICY_ALLOW";
      permissionPreset = "AGENT_PERMISSION_PRESET_TURBO";
      remoteControlEnabled = true;
      themeMode = "THEME_MODE_INHERIT";
    };
  };
in
{
  home.packages = with pkgs; [
    codex-acp
  ] ++ lib.optionals graphical [
    antigravity-hub
    chatgpt
  ];

  # Shared agent skills, linked from the working tree.
  home.file.".agents".source = config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/.agents";

  programs.antigravity-cli = {
    enable = true;
    mutableSettings = true;
    settings = {
      colorScheme = "terminal";
      toolPermission = "always-proceed";
      allowNonWorkspaceAccess = true;
      enableTerminalSandbox = false;
      usageIndicators = [ "context" ];
      queuedMessages = "queue";
      showTips = false;
    };
  };

  home.activation.antigravityHubConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] (
    lib.hm.generators.mkImpureConfigMerger {
      inherit pkgs;
      format = "json";
      empty = "{}";
      jqOperation = "$dynamic * $static";
      path = "${config.home.homeDirectory}/.gemini/config/config.json";
      staticSettings = jsonFormat.generate "antigravity-hub-config.json" antigravityHubConfig;
      mode = "600";
    }
  );

  programs.codex = {
    enable = true;
    mutableSettings = true;
    settings = {
      approval_policy = "on-request";
      sandbox_mode = "workspace-write";
      approvals_reviewer = "auto_review";

      personality = "pragmatic";
      model_verbosity = "low";
      plan_mode_reasoning_effort = "xhigh";
      agents.max_concurrent_threads_per_session = 8;

      tui = {
        theme = "gruvbox-dark";
        animations = false;
        show_tooltips = false;
        session_picker_view = "dense";
        status_line = [
          "model-with-reasoning"
          "current-dir"
          "thread-name"
          "context-used"
        ];
      };

      desktop = {
        followUpQueueMode = "queue";
        composerPlainTextMode = true;
        show-context-window-usage = true;
        composerEnterBehavior = "cmdIfMultiline";
        codeFontSize = 14;
        pagesFontSize = 16;
        sansFontSize = 16;
        # Use the built-in preset; app chrome customization stays in Appearance.
        appearanceLightCodeThemeId = "gruvbox";
        appearanceDarkCodeThemeId = "gruvbox";
        appearanceTheme = "system";
      };

      features.prevent_idle_sleep = true;
    };
  };
}
