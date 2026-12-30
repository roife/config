{ lib, pkgs, graphical, ... }:
{
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "antigravity-cli"
      "antigravity-hub"
      "chatgpt"
      "codeql"
      "google-chrome"
      "qq"
      "wechat"
    ];

  home.packages = with pkgs; [
    # Prefer LLVM, then GNU binutils, then GCC's bundled binutils (lower wins).
    (lib.setPrio 30 gcc)
    (lib.setPrio 20 binutils)
    gdb
    # Keep all LLVM tools on Nixpkgs' default LLVM version.
    llvmPackages.llvm
    llvmPackages.llvm.dev
    llvmPackages.clang
    llvmPackages.clang-tools
    llvmPackages.lld
    llvmPackages.lldb

    # Build and code intelligence
    gnumake
    cmake
    ninja
    pkg-config
    tree-sitter
    universal-ctags
    ast-grep
    hyperfine
    elan

    # Version control and shell utilities
    git-filter-repo
    gnupatch
    rsync
    wget
    unzip
    zip
    tokei

    # Writing, documents, and diagrams
    (aspellWithDicts (dicts: [ dicts.en ]))
    gnuplot
    plantuml
    pandoc
    tectonic
    graphviz
    d2
    mermaid-cli
    typst
    tinymist

    # Media
    exiftool
    ffmpeg
    icloudpd
    imagemagick

    # Accounts
    bitwarden-cli
  ] ++ lib.optionals graphical [
    # Workaround: nixpkgs-26.11 pins macOS QQ 7.0.2 whose upstream DMG returns 404.
    (if pkgs.stdenv.hostPlatform.isDarwin then
      qq.overrideAttrs (old: {
        version = "7.0.3-2026-11-03";
        src = old.src.overrideAttrs (oldSrc: {
          name = "QQ_7.0.3_261103_01.dmg";
          outputHash = "sha256-Lx2a4dHwK/fhsKYjOYF9TwFvSlncK9PAqiigz0yja7E=";
          buildCommand = builtins.replaceStrings
            [ "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.36/release/837fcb63/QQ_7.0.2_260924_01.dmg" ]
            [ "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.37/release/a8ffd03b/QQ_7.0.3_261103_01.dmg" ]
            oldSrc.buildCommand;
        });
      })
    else
      qq)
    wechat
    (darktable.override { withAi = true; })
  ];

  programs.ripgrep = {
    enable = true;
    arguments = [ "--smart-case" ];
  };
  programs.fd = {
    enable = true;
    hidden = true;
    ignores = [ ".git/" ];
  };
  programs.yt-dlp = {
    enable = true;
    settings = {
      embed-metadata = true;
      embed-thumbnail = true;
      no-playlist = true;
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
  programs.tealdeer = {
    enable = true;
    settings.updates.auto_update = true;
  };
}
