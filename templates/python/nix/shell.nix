{
  lib,
  stdenv,
  mkShell,
  just,
  nushell,
  python3,
  ruff,
  taplo,
  ty,
  uv,
  treefmt ? null,
}:
mkShell {
  packages = [
    just
    nushell
    python3
    ruff
    taplo
    ty
    uv
  ]
  ++ lib.optional (treefmt != null) treefmt;

  env = {
    # Keep uv on Nix's Python instead of downloading unpatched dynamic binaries.
    UV_PYTHON_PREFERENCE = "only-system";
    UV_PYTHON = lib.getExe python3;
    UV_PYTHON_DOWNLOADS = "never";
  }
  // lib.optionalAttrs stdenv.hostPlatform.isLinux {
    # Expose libstdc++ for binary PyPI wheels (numpy, etc.) when using uv locally.
    LD_LIBRARY_PATH = lib.makeLibraryPath [ stdenv.cc.cc.lib ];
  };
}
