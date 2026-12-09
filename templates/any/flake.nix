{
  description = "Language-agnostic project scaffolding";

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
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.flake-parts.flakeModules.easyOverlay
        inputs.treefmt-nix.flakeModule
      ];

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
          ...
        }:
        let
          pkg = import ./nix/package.nix { inherit pkgs; };
        in
        {
          overlayAttrs = {
            ${pkg.pname} = pkg;
          };

          treefmt = {
            projectRootFile = "flake.nix";
            programs = {
              nixfmt.enable = true;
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
              config.Entrypoint = [ (lib.getExe pkg) ];
            };
          };

          devShells.default = import ./nix/shell.nix {
            inherit pkgs;
            treefmt = config.treefmt.build.wrapper;
          };

          checks = {
            build = pkg;
            devShell = self'.devShells.default;
          };
        };
    };
}
