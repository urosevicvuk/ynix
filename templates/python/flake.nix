{
  description = "Python project (uv2nix)";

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

    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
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
          ...
        }:
        let
          # Pin Python locally (no top-level overlay -> zero nixpkgs cache misses).
          python = pkgs.python314;

          hasLock = builtins.pathExists ./pyproject.toml && builtins.pathExists ./uv.lock;

          pkg = pkgs.callPackage ./nix/package.nix {
            inherit python;
            inherit (inputs) pyproject-nix uv2nix pyproject-build-systems;
          };
        in
        {
          treefmt = {
            projectRootFile = "flake.nix";
            settings.global.excludes = [
              ".direnv/**"
              ".jj/**"
              ".venv/**"
            ];
            programs = {
              nixfmt.enable = true;
              ruff-format.enable = true;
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
            inherit pkgs python;
            treefmt = config.treefmt.build.wrapper;
            editableVenv = if hasLock then pkg.passthru.editableVenv else null;
          };

          checks = {
            build = pkg;
            devShell = self'.devShells.default;
            ruff = pkgs.runCommand "${pkg.pname}-ruff" { nativeBuildInputs = [ pkgs.ruff ]; } ''
              ruff check --no-cache ${pkg.passthru.src}
              touch $out
            '';
            ty = pkgs.runCommand "${pkg.pname}-ty" { nativeBuildInputs = [ pkgs.ty ]; } ''
              ty check --python ${pkg.passthru.devVenv}/bin/python ${pkg.passthru.src}
              touch $out
            '';
          }
          // lib.optionalAttrs (builtins.pathExists ./tests) {
            pytest = pkgs.runCommand "${pkg.pname}-pytest" { } ''
              ${pkg.passthru.devVenv}/bin/python -m pytest ${pkg.passthru.src}
              touch $out
            '';
          };
        };
    };
}
