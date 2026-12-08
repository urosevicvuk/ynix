{ ... }:
{
  flake.templates = {
    rust = {
      path = ../../templates/rust;
      description = "Rust project: flake-parts + Crane + rust-overlay (mold/wild, bacon, nextest, deny, container image, Nushell justfile)";
      welcomeText = ''
        # => Rust project (flake-parts + Crane + rust-overlay + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            cargo init
            cargo generate-lockfile
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            nix flake check                       # fmt + devShell + Crane build + clippy + nextest
            nix build .#image                     # build OCI container image

        Optional devShells:

            nix develop .#nightly                 # switch to Rust nightly
            nix develop .#wild                    # use the Rust `wild` linker
      '';
    };

    go = {
      path = ../../templates/go;
      description = "Go project: flake-parts + buildGoModule (gopls, golangci-lint, delve, gofumpt, gotestsum, govulncheck, container image)";
      welcomeText = ''
        # => Go project (flake-parts + buildGoModule + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            go mod init <module-path>
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            nix flake check                       # fmt + devShell + build/test -race + golangci-lint
            nix build .#image                     # build OCI container image
      '';
    };

    python = {
      path = ../../templates/python;
      description = "Python project: flake-parts + uv/ruff/ty + buildPythonApplication (container image, Nushell justfile)";
      welcomeText = ''
        # => Python project (flake-parts + uv/ruff/ty + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            uv init --package
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            nix flake check                       # fmt + devShell + build/pytest + ruff + ty
            nix build .#image                     # build OCI container image
      '';
    };

    any = {
      path = ../../templates/any;
      description = "Language-agnostic scaffolding: flake-parts + treefmt + callPackage + container image + CI + Nushell justfile";
      welcomeText = ''
        # => Language-agnostic Nix flake (flake-parts + treefmt + container image)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            just                                  # inspect Nushell tasks
            nix flake check                       # fmt + devShell + build
            nix build .#image                     # build OCI container image

        Customize nix/package.nix, nix/shell.nix, and flake.nix for your stack.
      '';
    };
  };
}
