{
  pkgs,
  lib,
  config,
  ...
}:
{
  languages.python = {
    enable = true;
    uv = {
      enable = true;
      sync.enable = lib.mkDefault (builtins.pathExists (config.devenv.root + "/pyproject.toml"));
    };
    venv.enable = true;
  };

  # Modern Python tooling written in Rust (Astral's stack).
  packages = with pkgs; [
    ruff
    ty
  ];

  treefmt.config.programs.ruff-format.enable = true;

  tasks = {
    "py:lint" = {
      package = pkgs.nushell;
      description = "Lint Python sources via ruff";
      before = [ "ci:all" ];
      exec = ''
        if ("pyproject.toml" | path exists) {
          ruff check .
        }
      '';
    };

    "py:typecheck" = {
      package = pkgs.nushell;
      description = "Type-check Python sources via ty";
      before = [ "ci:all" ];
      exec = ''
        if ("pyproject.toml" | path exists) {
          ty check
        }
      '';
    };

    "py:test" = {
      package = pkgs.nushell;
      description = "Run pytest via uv (when tests/ exists)";
      before = [ "ci:all" ];
      exec = ''
        if (("pyproject.toml" | path exists) and ("tests" | path exists)) {
          uv run pytest
        }
      '';
    };
  };
}
