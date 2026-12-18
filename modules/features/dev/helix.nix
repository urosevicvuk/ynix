{ self, ... }: {
  flake.nixosModules.dev.imports = [ self.nixosModules.helix ];

  flake.nixosModules.helix = { ... }: {
    home-manager.sharedModules = [ self.homeModules.helix ];
  };

  flake.homeModules.helix = { pkgs, lib, ... }: {
    programs.helix = {
      enable = true;

      settings = {
        editor = {
          shell = [
            (lib.getExe pkgs.nushell)
            "-c"
          ];
          line-number = "relative";
          cursorline = true;
          color-modes = true;
          true-color = true;
          bufferline = "multiple";
          insert-final-newline = true;
          trim-final-newlines = true;
          trim-trailing-whitespace = true;
          jump-label-alphabet = "fdsrevcxwaqz";
          file-picker = {
            hidden = false;
          };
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
          whitespace = {
            render.tab = "all";
            characters.tab = "→";
          };
          soft-wrap.enable = true;
        };

        keys = {
          normal = {
            D = "extend_to_line_end";
            A-w = "move_next_sub_word_start";
            A-b = "move_prev_sub_word_start";
            A-e = "move_next_sub_word_end";
            A-r = "reverse_selection_contents";
          };
          select = {
            D = "extend_to_line_end";
            A-w = "extend_next_sub_word_start";
            A-b = "extend_prev_sub_word_start";
            A-e = "extend_next_sub_word_end";
            A-r = "reverse_selection_contents";
          };
          insert = {
            A-r = "reverse_selection_contents";
          };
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
