{
  pkgs,
  treefmt,
}:
pkgs.mkShell {
  packages = with pkgs; [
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
    treefmt
  ];
}
