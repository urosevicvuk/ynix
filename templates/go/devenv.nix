{
  pkgs,
  config,
  ...
}:
{
  # Project-specific services, secrets, or packaging outputs go here.
  # Everything else (go, gopls, golangci-lint, delve, gofumpt, treefmt,
  # Nushell CI tasks) comes from `ynix/dev/base` + `ynix/dev/go`.

  # services.postgres.enable = true;
  # env.DATABASE_URL = config.secretspec.secrets.DATABASE_URL;
}
