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
          # Pin Go locally (no top-level overlay -> zero nixpkgs cache misses).
          go = pkgs.go_1_27;
          buildGoModule = pkgs.buildGo127Module;

          pkg = pkgs.callPackage ./nix/package.nix { inherit buildGoModule; };
        in
        {
          treefmt = {
            projectRootFile = "flake.nix";
            settings.global.excludes = [
              ".direnv/**"
              ".jj/**"
            ];
            programs = {
              gofumpt.enable = true;
              nixfmt.enable = true;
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
            inherit pkgs go;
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
