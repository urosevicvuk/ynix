{
  pkgs,
  treefmt,
}:
pkgs.mkShell {
  packages = with pkgs; [
    just
    nushell
    taplo
    treefmt
  ];
}
