{ lib, pkgs, ... }:
let
  rustupBin = "${pkgs.rustup}/bin/rustup";
  components = "clippy,rustfmt,rust-src,rust-analyzer";
in
{
  home.packages = with pkgs; [
    rustup
    pest-ide-tools
  ];

  home.activation.rustup = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${rustupBin} toolchain install stable nightly --component ${components} --allow-downgrade --no-self-update
    run ${rustupBin} default stable
  '';
}
