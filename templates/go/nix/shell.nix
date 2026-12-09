{
  pkgs,
  go,
  treefmt,
}:
pkgs.mkShell {
  packages = [
    go
    treefmt
  ]
  ++ (with pkgs; [
    delve
    gofumpt
    golangci-lint
    gopls
    gotestsum
    govulncheck
    just
    nushell
    taplo
  ]);
}
