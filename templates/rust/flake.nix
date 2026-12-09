{
  description = "Rust project";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    crane.url = "github:ipetkov/crane";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ inputs.treefmt-nix.flakeModule ];

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      perSystem =
        {
          config,
          lib,
          pkgs,
          self',
          system,
          ...
        }:
        let
          rustToolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
          craneLib = (inputs.crane.mkLib pkgs).overrideToolchain rustToolchain;
          pkg = pkgs.callPackage ./nix/package.nix { inherit craneLib; };
        in
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = [ inputs.rust-overlay.overlays.default ];
          };

          treefmt = {
            projectRootFile = "flake.nix";
            settings.global.excludes = [
              ".direnv/**"
              ".jj/**"
              "target/**"
            ];
            programs = {
              nixfmt.enable = true;
              rustfmt = {
                enable = true;
                package = rustToolchain;
              };
              taplo.enable = true;
            };
          };

          packages = {
            default = pkg;
            image = pkgs.dockerTools.streamLayeredImage {
              name = pkg.pname;
              tag = pkg.version;
              contents = [
                pkg
                pkgs.cacert
                pkgs.tzdata
              ];
              config = {
                Entrypoint = [ (lib.getExe pkg) ];
                Env = [
                  "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
                  "TZDIR=${pkgs.tzdata}/share/zoneinfo"
                ];
              };
            };
          };

          devShells.default = import ./nix/shell.nix {
            inherit pkgs rustToolchain;
            treefmt = config.treefmt.build.wrapper;
            extraNativeBuildInputs = lib.optionals (builtins.pathExists ./Cargo.toml) pkg.passthru.commonArgs.nativeBuildInputs;
            extraBuildInputs = lib.optionals (builtins.pathExists ./Cargo.toml) pkg.passthru.commonArgs.buildInputs;
          };

          checks = {
            build = pkg;
            devShell = self'.devShells.default;
            clippy = craneLib.cargoClippy (
              pkg.passthru.commonArgs
              // {
                inherit (pkg.passthru) cargoArtifacts;
                cargoClippyExtraArgs = "--all-targets --all-features -- --deny warnings";
              }
            );
            nextest = craneLib.cargoNextest (
              pkg.passthru.commonArgs
              // {
                inherit (pkg.passthru) cargoArtifacts;
                cargoNextestExtraArgs = "--no-tests=pass";
              }
            );
          }
          // lib.optionalAttrs (builtins.pathExists ./deny.toml) {
            deny = craneLib.cargoDeny { inherit (pkg.passthru.commonArgs) src; };
          };
        };
    };
}
