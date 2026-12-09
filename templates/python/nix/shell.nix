{
  pkgs,
  treefmt,
}:
pkgs.mkShell {
  packages = with pkgs; [
    just
    nushell
    python3
    ruff
    taplo
    ty
    uv
    treefmt
  ];

  env = {
    # Keep uv on Nix's pinned Python instead of downloading unpatched binaries.
    UV_PYTHON_PREFERENCE = "only-system";
    UV_PYTHON = pkgs.lib.getExe pkgs.python3;
    UV_PYTHON_DOWNLOADS = "never";
  };
}
