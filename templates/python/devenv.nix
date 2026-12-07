{
  pkgs,
  config,
  ...
}:
{
  # Project-specific services, secrets, or native libs go here.
  # Everything else (Python, uv + auto-sync, ruff, ty, treefmt,
  # Nushell CI tasks) comes from `ynix/dev/base` + `ynix/dev/python`.

  # languages.python.version = "3.13";
  # env.API_KEY = config.secretspec.secrets.API_KEY;
}
