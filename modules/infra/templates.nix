{ ... }:
{
  flake.templates = {
    rust = {
      path = ../../templates/rust;
      description = "Rust project: flake-parts + rust-overlay + Crane + overlay + container image + Nushell justfile";
      welcomeText = ''
        # => Rust project (flake-parts + rust-overlay + Crane + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            cargo init
            cargo generate-lockfile
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            nix flake check                       # fmt + devShell + build + clippy + nextest
            nix build .#image                     # build OCI container image
      '';
    };

    go = {
      path = ../../templates/go;
      description = "Go project: flake-parts + pinned Go overlay + buildGoModule + container image + Nushell justfile";
      welcomeText = ''
        # => Go project (flake-parts + pinned Go overlay + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            go mod init <module-path>
            # Update `pname` in nix/package.nix to match your module name
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            nix flake check                       # fmt + devShell + build/test -race + golangci-lint
            nix build .#image                     # build OCI container image
      '';
    };

    python = {
      path = ../../templates/python;
      description = "Python project: flake-parts + pinned Python overlay + uv/ruff/ty + container image + Nushell justfile";
      welcomeText = ''
        # => Python project (flake-parts + pinned Python overlay + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            uv init --package
            nix fmt                               # format generated pyproject.toml
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            nix flake check                       # fmt + devShell + build + ruff + ty
            nix build .#image                     # build OCI container image
      '';
    };

    any = {
      path = ../../templates/any;
      description = "Language-agnostic scaffolding: flake-parts + easyOverlay + treefmt + container image + Nushell justfile";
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
