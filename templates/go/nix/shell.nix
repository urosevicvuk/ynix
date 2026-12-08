{
  lib,
  mkShell,
  delve,
  go,
  gofumpt,
  golangci-lint,
  gopls,
  gotestsum,
  govulncheck,
  just,
  nushell,
  taplo,
  treefmt ? null,
}:
mkShell {
  packages = [
    delve
    go
    gofumpt
    golangci-lint
    gopls
    gotestsum
    govulncheck
    just
    nushell
    taplo
  ]
  ++ lib.optional (treefmt != null) treefmt;
}
