{
  description = "Publishable Rust crate (flake-parts + Crane packaging/checks; devenv for local DX)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    systems.url = "github:nix-systems/default-linux";

    crane.url = "github:ipetkov/crane";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import inputs.systems;

      perSystem =
        {
          pkgs,
          lib,
          ...
        }:
        let
          hasCargo = builtins.pathExists ./Cargo.toml;
          craneLib = inputs.crane.mkLib pkgs;

          commonArgs = {
            src = craneLib.cleanCargoSource ./.;
            strictDeps = true;
            nativeBuildInputs = [ pkgs.pkg-config ];
            buildInputs = [ ];
          };

          cargoArtifacts = craneLib.buildDepsOnly commonArgs;
          pkg = craneLib.buildPackage (commonArgs // { inherit cargoArtifacts; });
        in
        {
          packages = lib.mkIf hasCargo {
            default = pkg;
          };

          checks = lib.mkIf hasCargo {
            build = pkg;
            clippy = craneLib.cargoClippy (
              commonArgs
              // {
                inherit cargoArtifacts;
                cargoClippyExtraArgs = "--all-targets -- --deny warnings";
              }
            );
            nextest = craneLib.cargoNextest (commonArgs // { inherit cargoArtifacts; });
          };

          formatter = pkgs.nixfmt;
        };
    };
}
