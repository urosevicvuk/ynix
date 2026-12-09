{ self, ... }: {
  flake.nixosModules.dev.imports = [ self.nixosModules.helix ];

  flake.nixosModules.helix = { ... }: {
    home-manager.sharedModules = [ self.homeModules.helix ];
  };

  flake.homeModules.helix = { pkgs, ... }: {
    programs.helix = {
      enable = true;

      settings = {
        editor = {
          line-number = "relative";
          cursorline = true;
          color-modes = true;
          true-color = true;
          bufferline = "multiple";
          end-of-line-diagnostics = "hint";
          inline-diagnostics = {
            cursor-line = "warning";
            other-lines = "error";
          };
          lsp = {
            display-messages = true;
            display-inlay-hints = true;
          };
          cursor-shape = {
            insert = "bar";
            normal = "block";
            select = "underline";
          };
          indent-guides = {
            render = true;
            character = "▏";
          };
          soft-wrap.enable = true;
        };
      };

      languages = {
        language-server = {
          rust-analyzer.config = {
            check.command = "clippy";
            cargo.allFeatures = true;
          };
          nixd.command = "${pkgs.nixd}/bin/nixd";
          just-lsp.command = "${pkgs.just-lsp}/bin/just-lsp";
          ty = {
            command = "ty";
            args = [ "server" ];
          };
          ruff = {
            command = "ruff";
            args = [ "server" ];
          };
        };

        language = [
          {
            name = "rust";
            auto-format = true;
          }
          {
            name = "go";
            auto-format = true;
            formatter.command = "gofumpt";
          }
          {
            name = "python";
            language-servers = [
              "ty"
              "ruff"
            ];
            auto-format = true;
          }
          {
            name = "nix";
            language-servers = [ "nixd" ];
            auto-format = true;
            formatter.command = "${pkgs.nixfmt}/bin/nixfmt";
          }
          {
            name = "toml";
            auto-format = true;
            formatter = {
              command = "${pkgs.taplo}/bin/taplo";
              args = [
                "fmt"
                "-"
              ];
            };
          }
          {
            name = "nu";
            auto-format = false;
          }
          {
            name = "just";
            language-servers = [ "just-lsp" ];
          }
        ];
      };
    };
  };
}
