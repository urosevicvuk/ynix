{ pkgs, ... }: {
  languages.go.enable = true;

  packages = with pkgs; [
    delve
    gofumpt
    golangci-lint
    gopls
  ];

  treefmt.config.programs.gofumpt.enable = true;

  tasks = {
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
  };
}
