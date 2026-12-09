{ pkgs }:
let
  pname = "app"; # Match your go.mod binary name
in
pkgs.buildGoModule {
  inherit pname;
  version = "0.1.0";
  src = ../.;

  # Set to pkgs.lib.fakeHash (then replace with the reported hash) once external Go deps are added.
  vendorHash = null;

  checkFlags = [ "-race" ];

  meta.mainProgram = pname;
}
