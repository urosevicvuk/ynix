{ ... }: {
  flake.templates = {
    rust = {
      path = ../../templates/rust;
      description = "Rust app: composable devenv (rust-overlay, mold/wild, bacon, nextest, deny, secretspec, Nushell tasks)";
      welcomeText = ''
        # => Rust project (devenv + Nushell tasks + SecretSpec)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: devenv shell
            cargo init
            devenv tasks list                     # inspect Nushell tasks
            devenv test                           # run fmt + clippy + nextest + deny

        Optional profiles:
            devenv shell -P nightly               # switch to Rust nightly
            devenv shell -P wild                  # use the Rust `wild` linker
      '';
    };

    rust-crate = {
      path = ../../templates/rust-crate;
      description = "Publishable Rust crate: flake-parts + Crane packaging/checks + composable devenv DX";
      welcomeText = ''
        # => Publishable Rust crate (flake-parts + Crane + devenv)

        Next steps:

            jj git init --colocate
            direnv allow                          # or: devenv shell
            cargo init
            cargo generate-lockfile
            nix flake check                       # Crane build + clippy + nextest
      '';
    };

    go = {
      path = ../../templates/go;
      description = "Go app: composable devenv (go, gopls, golangci-lint, delve, gofumpt, secretspec, Nushell tasks)";
      welcomeText = ''
        # => Go project (devenv + Nushell tasks + SecretSpec)

        Next steps:

            jj git init --colocate
            direnv allow
            go mod init <module-path>
            devenv tasks list
            devenv test                           # fmt + golangci-lint + go test -race
      '';
    };

    python = {
      path = ../../templates/python;
      description = "Python app: composable devenv (uv, ruff, ty, secretspec, Nushell tasks)";
      welcomeText = ''
        # => Python project (devenv + uv/ruff/ty + Nushell tasks + SecretSpec)

        Next steps:

            jj git init --colocate
            direnv allow
            uv init --package
            devenv tasks list
            devenv test                           # fmt + ruff + ty + pytest
      '';
    };

    polyglot = {
      path = ../../templates/polyglot;
      description = "Polyglot app: compose any mix of Rust, Go, and Python devenv profiles";
      welcomeText = ''
        # => Polyglot project (Rust + Go + Python via devenv imports)

        Next steps:

            # Remove unused language imports in devenv.yaml
            jj git init --colocate
            direnv allow
            devenv tasks list
      '';
    };
  };
}
