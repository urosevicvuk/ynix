{
  pkgs,
  python,
  treefmt,
  editableVenv ? null,
}:
pkgs.mkShell {
  packages = [
    (if editableVenv != null then editableVenv else python)
    treefmt
  ]
  ++ (with pkgs; [
    just
    nushell
    ruff
    taplo
    ty
    uv
  ]);

  env = {
    UV_PYTHON_DOWNLOADS = "never";
  }
  // (
    if editableVenv != null then
      {
        UV_NO_SYNC = "1";
        UV_PYTHON = "${editableVenv}/bin/python";
      }
    else
      {
        UV_PYTHON_PREFERENCE = "only-system";
        UV_PYTHON = pkgs.lib.getExe python;
      }
  );

  shellHook = pkgs.lib.optionalString (editableVenv != null) ''
    unset PYTHONPATH
    export REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
  '';
}
