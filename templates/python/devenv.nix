{
  pkgs,
  config,
  ...
}:
{
  languages.python = {
    enable = true;
    uv = {
      enable = true;
      sync.enable = builtins.pathExists (config.devenv.root + "/pyproject.toml");
    };
    venv.enable = true;
  };

  packages = with pkgs; [
    nushell
    ruff
    taplo
    ty
  ];

  env = {
    # API_KEY = config.secretspec.secrets.API_KEY;
  };

  treefmt = {
    enable = true;
    config = {
      settings.global.excludes = [
        ".devenv/**"
        ".direnv/**"
        ".jj/**"
        ".venv/**"
      ];
      programs = {
        nixfmt.enable = true;
        ruff-format.enable = true;
        taplo.enable = true;
      };
    };
  };

  tasks = {
    "fmt:write" = {
      package = pkgs.nushell;
      description = "Format all files with treefmt";
      exec = "treefmt";
    };

    "fmt:check" = {
      package = pkgs.nushell;
      description = "Verify formatting without modifying files";
      after = [ "devenv:treefmt:run" ];
      before = [ "ci:all" ];
      exec = "treefmt --fail-on-change";
    };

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

    "ci:all" = {
      package = pkgs.nushell;
      description = "Run all formatting, lint, typecheck, and test checks";
      before = [ "devenv:enterTest" ];
      exec = ''print $"(ansi green_bold)All CI checks passed.(ansi reset)"'';
    };
  };
}
