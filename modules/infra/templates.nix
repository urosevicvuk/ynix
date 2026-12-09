{ ... }:
{
  flake.templates = {
    rust = {
      path = ../../templates/rust;
      description = "Rust project: flake-parts + rust-overlay + Crane + treefmt + OCI image + Nushell justfile";
      welcomeText = ''
        # => Rust project (flake-parts + rust-overlay + Crane + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            cargo init
            cargo generate-lockfile
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            just check                            # fmt + devShell + build + clippy + nextest
            just image                            # build OCI container stream (./result | podman load)
      '';
    };

    go = {
      path = ../../templates/go;
      description = "Go project: flake-parts + pinned Go + buildGoModule + treefmt + OCI image + Nushell justfile";
      welcomeText = ''
        # => Go project (flake-parts + pinned Go + buildGoModule + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            go mod init <module-path>
            # Update `pname` in nix/package.nix to match your module name
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            just check                            # fmt + devShell + build/test -race + golangci-lint
            just image                            # build OCI container stream (./result | podman load)
      '';
    };

    python = {
      path = ../../templates/python;
      description = "Python project: flake-parts + uv2nix + ruff/ty + treefmt + OCI image + Nushell justfile";
      welcomeText = ''
        # => Python project (flake-parts + uv2nix + ruff/ty + Nushell justfile)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            uv init --package
            uv lock
            nix fmt                               # format generated pyproject.toml
            jj status                             # snapshot files so Nix flake sees them
            just                                  # inspect Nushell tasks
            just check                            # fmt + devShell + uv2nix build + ruff + ty (+ pytest)
            just image                            # build OCI container stream (./result | podman load)
      '';
    };

    any = {
      path = ../../templates/any;
      description = "Language-agnostic scaffolding: flake-parts + treefmt + OCI image + Nushell justfile";
      welcomeText = ''
        # => Language-agnostic Nix flake (flake-parts + treefmt + OCI image)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: nix develop
            just                                  # inspect Nushell tasks
            just check                            # fmt + devShell + build
            just image                            # build OCI container stream (./result | podman load)

        Customize nix/package.nix, nix/shell.nix, and flake.nix for your stack.
      '';
    };
  };
}
