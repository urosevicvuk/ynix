{
  description = "Go project";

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
      # Change this one line to pin/bump Go across the entire repo (build, shell, tools).
      goOverlay = final: _prev: {
        go = final.go_1_27;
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
            overlays = [ goOverlay ];
          };

          overlayAttrs = {
            ${pkg.pname} = pkg;
          };

          treefmt = {
            projectRootFile = "flake.nix";
            programs = {
              gofumpt.enable = true;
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
            lint = pkg.overrideAttrs (old: {
              pname = "${pkg.pname}-lint";
              nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.golangci-lint ];
              buildPhase = ''
                runHook preBuild
                HOME=$TMPDIR golangci-lint run ./...
                runHook postBuild
              '';
              doCheck = false;
              installPhase = "touch $out";
            });
          };
        };
    };
}
