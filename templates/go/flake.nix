{
  description = "Go project (flake-parts + buildGoModule + container image)";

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
    let
      hasGoMod = builtins.pathExists ./go.mod;
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ inputs.treefmt-nix.flakeModule ];

      systems = import inputs.systems;

      flake.overlays.default =
        final: prev:
        prev.lib.optionalAttrs hasGoMod (
          let
            pkg = final.callPackage ./nix/package.nix { };
          in
          {
            ${pkg.pname} = pkg;
          }
        );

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
              gofumpt.enable = true;
              nixfmt.enable = true;
              taplo.enable = true;
            };
          };

          packages = lib.optionalAttrs hasGoMod (
            {
              default = pkg;
            }
            // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
              inherit image;
            }
          );

          devShells.default = pkgs.callPackage ./nix/shell.nix {
            treefmt = config.treefmt.build.wrapper;
          };

          checks = {
            devShell = self'.devShells.default;
          }
          // lib.optionalAttrs hasGoMod {
            build = pkg;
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
