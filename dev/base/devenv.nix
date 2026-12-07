{
  pkgs,
  lib,
  ...
}:
{
  # Nushell-first base profile shared by all language environments.
  packages = with pkgs; [
    nushell
    taplo
  ];

  # Unified formatting across Nix, TOML, and every imported language profile.
  treefmt = {
    enable = true;
    config = {
      settings.global.excludes = [
        ".devenv/**"
        ".direnv/**"
        ".jj/**"
        ".venv/**"
        "target/**"
      ];
      programs = {
        nixfmt.enable = true;
        taplo.enable = true;
      };
    };
  };

  # Nushell-native tasks (replaces justfile / Makefile / Taskfile).
  # Language profiles hook their lint/test/audit tasks via `before = [ "ci:all" ];`.
  tasks = {
    "fmt:write" = {
      package = pkgs.nushell;
      description = "Format the repository with treefmt";
      exec = "treefmt";
    };

    "fmt:check" = {
      package = pkgs.nushell;
      description = "Verify formatting without modifying files";
      after = [ "devenv:treefmt:run" ];
      before = [ "ci:all" ];
      exec = "treefmt --fail-on-change";
    };

    "ci:all" = {
      package = pkgs.nushell;
      description = "Run all formatting, lint, audit, and test checks";
      before = [ "devenv:enterTest" ];
      exec = ''print $"(ansi green_bold)All CI checks passed.(ansi reset)"'';
    };
  };
}
