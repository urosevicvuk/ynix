{
  pkgs,
  config,
  ...
}:
{
  # Project-specific native libs, services, secrets, or packaging outputs go here.
  # Everything else (Rust toolchain, mold/wild, bacon, nextest, deny, treefmt,
  # Nushell CI tasks) comes from `ynix/dev/base` + `ynix/dev/rust`.

  # packages = with pkgs; [ openssl ];
  # services.postgres.enable = true;
  # env.DATABASE_URL = config.secretspec.secrets.DATABASE_URL;

  # Build the project natively as a Nix package (`devenv build outputs.app`):
  # outputs.app = config.languages.rust.import ./. {};
}
