{ self, ... }: {
  flake.nixosModules.dev.imports = [ self.nixosModules.helix ];

  flake.nixosModules.helix = { ... }: {
    home-manager.sharedModules = [ self.homeModules.helix ];
  };

  flake.homeModules.helix = { pkgs, lib, ... }: let
    typstZathura = pkgs.writeShellApplication {
      name = "typst-zathura";
      runtimeInputs = with pkgs; [
        bash
        coreutils
        git
        typst
        util-linux
      ];
      text = ''
        once=false
        if [ "''${1:-}" = "--once" ]; then
          once=true
          shift
        fi

        file="''${1:-}"
        if [ -z "$file" ]; then
          echo "Usage: typst-zathura [--once] <file.typ>" >&2
          exit 1
        fi

        case "$file" in
          *.typ) ;;
          *)
            echo "Not a .typ file: $file" >&2
            exit 1
            ;;
        esac

        abs_file="$(realpath "$file")"
        abs_dir="$(dirname "$abs_file")"
        pdf="''${abs_file%.typ}.pdf"

        if [ -n "''${TYPST_ROOT:-}" ]; then
          root="$(realpath "$TYPST_ROOT")"
        elif root="$(git -C "$abs_dir" rev-parse --show-toplevel 2>/dev/null)"; then
          :
        elif command -v jj >/dev/null 2>&1 && root="$(jj -R "$abs_dir" workspace root 2>/dev/null)"; then
          :
        else
          root="$abs_dir"
        fi

        case "$abs_file" in
          "$root"/*) ;;
          *) root="$abs_dir" ;;
        esac

        typst compile --root "$root" "$abs_file" "$pdf"

        if [ "$once" = true ]; then
          exit 0
        fi

        # shellcheck disable=SC2016
        setsid -f bash -c '
          typst watch --root "$1" "$2" "$3" >/dev/null 2>&1 &
          watch_pid=$!
          trap "kill $watch_pid 2>/dev/null" EXIT INT TERM
          zathura "$3" >/dev/null 2>&1
        ' _ "$root" "$abs_file" "$pdf" </dev/null >/dev/null 2>&1
      '';
    };
  in {
    home.packages = [ typstZathura ];

    programs.helix = {
      enable = true;

      extraPackages = with pkgs; [
        dockerfile-language-server
        helm-ls
        markdown-oxide
        terraform-ls
        yaml-language-server
      ];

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
            space.t = {
              z = [
                ":w"
                ":sh ${lib.getExe typstZathura} '%{buffer_name}'"
              ];
              e = [
                ":w"
                ":sh ${lib.getExe typstZathura} --once '%{buffer_name}'"
              ];
            };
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
          tinymist = {
            command = "${pkgs.tinymist}/bin/tinymist";
            config = {
              # Keep "never" so normal editing doesn't leave stray PDFs;
              # use <space>tz to start live on-save Zathura preview, or change to "onSave"/"onType".
              exportPdf = "never";
              lint.enabled = true;
            };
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
          {
            name = "typst";
            language-servers = [ "tinymist" ];
            auto-format = true;
            formatter.command = "${pkgs.typstyle}/bin/typstyle";
          }
        ];
      };
    };
  };
}
