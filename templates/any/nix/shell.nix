{
  lib,
  mkShell,
  just,
  nushell,
  taplo,
  treefmt ? null,
}:
mkShell {
  packages = [
    just
    nushell
    taplo
  ]
  ++ lib.optional (treefmt != null) treefmt;
}
