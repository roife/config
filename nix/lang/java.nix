{ config, pkgs, ... }:
let
  jdkHome = config.programs.java.package.home;
in
{
  programs.java = {
    enable = true;
    package = pkgs.jdk21;
  };
  home.packages = [ pkgs.jdt-language-server ];
  home.file.".jdks/21".source = jdkHome;
  home.sessionVariables = {
    JAVA21_HOME = jdkHome;
    JDTLS_JAVA_HOME = jdkHome;
  };
}
