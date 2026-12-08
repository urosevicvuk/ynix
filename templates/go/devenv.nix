{
  pkgs,
  config,
  ...
}:
{
  languages.go.enable = true;

  packages = with pkgs; [
    delve
    gofumpt
    golangci-lint
    gopls
    nushell
    taplo
  ];

  env = {
    # DATABASE_URL = config.secretspec.secrets.DATABASE_URL;
  };

  # services.postgres.enable = true;

  treefmt = {
    enable = true;
    config = {
      settings.global.excludes = [
        ".devenv/**"
        ".direnv/**"
        ".jj/**"
      ];
      programs = {
        gofumpt.enable = true;
        nixfmt.enable = true;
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

    "go:lint" = {
      package = pkgs.nushell;
      description = "Lint Go packages via golangci-lint";
      before = [ "ci:all" ];
      exec = ''
        if ("go.mod" | path exists) {
          golangci-lint run ./...
        }
      '';
    };

    "go:test" = {
      package = pkgs.nushell;
      description = "Run Go tests with race detector";
      before = [ "ci:all" ];
      exec = ''
        if ("go.mod" | path exists) {
          go test -race ./...
        }
      '';
    };

    "go:build" = {
      package = pkgs.nushell;
      description = "Build all Go packages";
      exec = "go build ./...";
    };

    "go:tidy" = {
      package = pkgs.nushell;
      description = "Tidy go.mod and go.sum";
      exec = "go mod tidy";
    };

    "ci:all" = {
      package = pkgs.nushell;
      description = "Run all formatting, lint, and test checks";
      before = [ "devenv:enterTest" ];
      exec = ''print $"(ansi green_bold)All CI checks passed.(ansi reset)"'';
    };
  };
}
