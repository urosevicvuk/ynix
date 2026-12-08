{
  description = "Language-agnostic project scaffolding (flake-parts + treefmt + container image)";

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
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ inputs.treefmt-nix.flakeModule ];

      systems = import inputs.systems;

      flake.overlays.default = final: _prev: {
        app = final.callPackage ./nix/package.nix { };
      };

      perSystem =
        {
          config,
          lib,
          pkgs,
          self',
          ...
        }:
        let
          pkg = pkgs.callPackage ./nix/package.nix { };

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
        in
        {
          treefmt = {
            projectRootFile = "flake.nix";
            settings.global.excludes = [
              ".direnv/**"
              ".jj/**"
            ];
            programs = {
              nixfmt.enable = true;
              taplo.enable = true;
            };
          };

          packages = {
            default = pkg;
          }
          // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
            inherit image;
          };

          devShells.default = pkgs.callPackage ./nix/shell.nix {
            treefmt = config.treefmt.build.wrapper;
          };

          checks = {
            build = pkg;
            devShell = self'.devShells.default;
          };
        };
    };
}
