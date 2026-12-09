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

  outputs = inputs @ {flake-parts, ...}:
    flake-parts.lib.mkFlake {inherit inputs;} {
      imports = [
        inputs.flake-parts.flakeModules.easyOverlay
        inputs.treefmt-nix.flakeModule
      ];

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      perSystem = {
        config,
        lib,
        pkgs,
        self',
        system,
        ...
      }: let
        rustToolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
        craneLib = (inputs.crane.mkLib pkgs).overrideToolchain rustToolchain;
        pkg = import ./nix/package.nix {inherit pkgs craneLib;};
      in {
        _module.args.pkgs = import inputs.nixpkgs {
          inherit system;
          overlays = [inputs.rust-overlay.overlays.default];
        };

        overlayAttrs = {
          ${pkg.pname} = pkg;
        };

        treefmt = {
          projectRootFile = "flake.nix";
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
          image = pkgs.dockerTools.buildLayeredImage {
            name = pkg.pname;
            tag = "latest";
            contents = [
              pkg
              pkgs.cacert
            ];
            config.Entrypoint = [(lib.getExe pkg)];
          };
        };

        devShells.default = import ./nix/shell.nix {
          inherit pkgs rustToolchain;
          treefmt = config.treefmt.build.wrapper;
        };

        checks =
          {
            build = pkg;
            devShell = self'.devShells.default;
            clippy = craneLib.cargoClippy {
              src = craneLib.cleanCargoSource ./.;
              inherit (pkg) cargoArtifacts;
              cargoClippyExtraArgs = "--all-targets --all-features -- --deny warnings";
            };
            nextest = craneLib.cargoNextest {
              src = craneLib.cleanCargoSource ./.;
              inherit (pkg) cargoArtifacts;
              cargoNextestExtraArgs = "--no-tests=pass";
            };
          }
          // lib.optionalAttrs (builtins.pathExists ./deny.toml) {
            deny = craneLib.cargoDeny {src = craneLib.cleanCargoSource ./.;};
          };
      };
    };
}
