{ user, ... }:
{
  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user = {
        name = user.name;
        inherit (user) email;
      };
      core.quotepath = false;
      feature.manyFiles = true;
      init.defaultBranch = "main";
      fetch.prune = true;
      push.autoSetupRemote = true;
      rerere.enabled = true;
      merge.conflictStyle = "zdiff3";
      diff.algorithm = "histogram";
      github.user = user.name;
      # Use GitHub's SSH endpoint on port 443 without managing ~/.ssh/config.
      url."ssh://git@ssh.github.com:443/".insteadOf = [
        "git@github.com:"
        "ssh://git@github.com/"
      ];
    };
  };

  xdg.configFile."git/ignore".source = ./gitignore;

  programs.difftastic = {
    enable = true;
    git.enable = true;
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = false;
    settings = {
      prefer_editor_prompt = "enabled";
      aliases.co = "pr checkout";
      color_labels = "enabled";
      spinner = "disabled";
    };
  };
}
