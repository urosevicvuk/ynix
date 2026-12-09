{
  description = "Python project";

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
    let
      # Change this one block to pin/bump Python across the entire repo (build, shell, uv, ty).
      pythonOverlay = final: _prev: {
        python3 = final.python314;
        python3Packages = final.python314Packages;
      };
    in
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
          system,
          ...
        }:
        let
          pkg = import ./nix/package.nix { inherit pkgs; };
        in
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = [ pythonOverlay ];
          };

          overlayAttrs = {
            ${pkg.pname} = pkg;
          };

          treefmt = {
            projectRootFile = "flake.nix";
            programs = {
              nixfmt.enable = true;
              ruff-format.enable = true;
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
            ruff = pkgs.runCommand "ruff-check" { nativeBuildInputs = [ pkgs.ruff ]; } ''
              ruff check --no-cache ${./.}
              touch $out
            '';
            ty = pkgs.runCommand "ty-check" { nativeBuildInputs = [ pkgs.ty ]; } ''
              ty check --python ${lib.getExe pkgs.python3} ${./.}
              touch $out
            '';
          };
        };
    };
}
