{
  description = "Rust project (flake-parts + Crane + rust-overlay + container image)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    systems.url = "github:nix-systems/default";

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
    let
      hasCargo = builtins.pathExists ./Cargo.toml && builtins.pathExists ./Cargo.lock;
      toolchainToml = (builtins.fromTOML (builtins.readFile ./rust-toolchain.toml)).toolchain;

      mkBuildToolchain =
        pkgs:
        pkgs.rust-bin.fromRustupToolchain {
          inherit (toolchainToml) channel;
          profile = "minimal";
          components = [ "clippy" ];
        };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ inputs.treefmt-nix.flakeModule ];

      systems = import inputs.systems;

      flake.overlays.default =
        final: prev:
        prev.lib.optionalAttrs hasCargo (
          let
            pkgsWithRust = prev.extend inputs.rust-overlay.overlays.default;
            craneLib = (inputs.crane.mkLib pkgsWithRust).overrideToolchain (mkBuildToolchain pkgsWithRust);
            meta = craneLib.crateNameFromCargoToml { cargoToml = ./Cargo.toml; };
          in
          {
            ${meta.pname} = final.callPackage ./nix/package.nix { inherit craneLib; };
          }
        );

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
          rustDevToolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
          rustNightlyToolchain = pkgs.rust-bin.selectLatestNightlyWith (
            toolchain:
            toolchain.default.override {
              extensions = [
                "rust-analyzer"
                "rust-src"
              ];
            }
          );

          craneLib = (inputs.crane.mkLib pkgs).overrideToolchain (mkBuildToolchain pkgs);
          pkg = pkgs.callPackage ./nix/package.nix { inherit craneLib; };

          image = pkgs.dockerTools.buildLayeredImage {
            name = pkg.pname;
            tag = "latest";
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

          mkShellWith =
            {
              rustToolchain,
              useWild ? false,
            }:
            pkgs.callPackage ./nix/shell.nix {
              inherit rustToolchain useWild;
              treefmt = config.treefmt.build.wrapper;
              extraNativeBuildInputs = lib.optionals hasCargo pkg.passthru.commonArgs.nativeBuildInputs;
              extraBuildInputs = lib.optionals hasCargo pkg.passthru.commonArgs.buildInputs;
            };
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
                package = rustDevToolchain;
              };
              taplo.enable = true;
            };
          };

          packages = lib.optionalAttrs hasCargo (
            {
              default = pkg;
            }
            // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
              inherit image;
            }
          );

          devShells = {
            default = mkShellWith { rustToolchain = rustDevToolchain; };
            wild = mkShellWith {
              rustToolchain = rustDevToolchain;
              useWild = true;
            };
            nightly = mkShellWith { rustToolchain = rustNightlyToolchain; };
          };

          checks = {
            devShell = self'.devShells.default;
          }
          // lib.optionalAttrs hasCargo (
            {
              build = pkg;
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
            }
          );
        };
    };
}
