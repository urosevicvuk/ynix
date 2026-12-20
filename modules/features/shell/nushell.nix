{ self, inputs, ... }: {
  flake.nixosModules.shell.imports = [ self.nixosModules.nushell ];

  flake.nixosModules.nushell = { ... }: {
    home-manager.sharedModules = [ self.homeModules.nushell ];
  };

  flake.homeModules.nushell =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      theme = config.theme.active;
      muted = theme.base03;
      dim = theme.base04;
      accent = theme.base0D;
      red = theme.base08;
      orange = theme.base09;
      yellow = theme.base0A;
      green = theme.base0B;
      cyan = theme.base0C;
      magenta = theme.base0E;
      idExe = lib.getExe' pkgs.coreutils "id";
      killExe = lib.getExe' pkgs.coreutils "kill";
      testExe = lib.getExe' pkgs.coreutils "test";

      promptNu = pkgs.writeText "prompt.nu" ''
        use std null_device

        # One-time startup snapshots (zero per-prompt overhead)
        if ($env.__BASE_NIX_PATH? | is-empty) and ($env.IN_NIX_SHELL? | is-empty) {
          $env.__BASE_NIX_PATH = (
            $env.PATH
            | where { str starts-with "/nix/store/" }
            | str join (char esep)
          )
        }
        $env.__IS_ROOT = ((^${idExe} -u | str trim) == "0")
        $env.__IN_CONTAINER = (("/.dockerenv" | path exists) or ("/run/.containerenv" | path exists))
        $env.__cmd_ran = false

        # Track executed command name (for k8s auto-trigger + post-command footer)
        $env.config.hooks.pre_execution ++= [{||
          let line = (commandline | str trim)
          if ($line | is-not-empty) {
            $env.__cmd_ran = true
            $env.__last_cmd = ($line | split row --regex '\s+' | get 0? | default "")
          }
        }]

        # Snapshot base SHLVL per terminal window/tmux pane on first interactive prompt,
        # and print a clean post-command footer right under output on failure or >2s commands.
        $env.config.hooks.pre_prompt ++= [{||
          let pane_key = $"($env.TMUX_PANE? | default "")|($env.KITTY_WINDOW_ID? | default "")"
          if ($env.__BASE_SHLVL_PANE? | default "") != $pane_key {
            $env.__BASE_SHLVL_PANE = $pane_key
            $env.__BASE_SHLVL = ($env.SHLVL? | default "1")
          }

          if ($env.__cmd_ran? | default false) {
            $env.__cmd_ran = false

            let code = ($ans.exit_code? | default ($env.LAST_EXIT_CODE? | default 0))
            let dur = ($ans.duration? | default 0sec)

            let footer = if $code != 0 {
              let signal = if $code < 0 or ($code > 128 and $code < 256) {
                try {
                  ^${killExe} --list (if $code < 0 { 0 - $code } else { $code }) err> $null_device | str trim
                }
              }
              let err_label = if ($signal | is-not-empty) { $"SIG($signal):($code)" } else { $"($code)" }
              let parts = ([
                $"(ansi {fg: '${red}', attr: b})✗ ($err_label)(ansi reset)"
                (if $dur > 0sec { $"(ansi {fg: '${yellow}'})⏱ ($dur)(ansi reset)" })
              ] | compact)
              $parts | str join $"(ansi {fg: '${muted}'}) • (ansi reset)"
            } else if $dur > 2sec {
              $"(ansi {fg: '${yellow}'})⏱ ($dur)(ansi reset)"
            }

            if ($footer | is-not-empty) {
              print $"  (ansi {fg: '${muted}'})↳(ansi reset) ($footer)"
            }

            if ($env.__last_cmd? | default "") != "clear" {
              print ""
            }
          }
        }]

        def __prompt_ancestors [cwd: path]: nothing -> list<path> {
          generate {|dir|
            $dir
            | path dirname
            | if $in != $dir { { out: $dir, next: $in } } else { { out: $dir } }
          } $cwd
        }

        def __prompt_frame_color []: nothing -> string {
          if ($env.__IS_ROOT? | default false) { '${red}' } else { '${muted}' }
        }

        def __prompt_root []: nothing -> any {
          if ($env.__IS_ROOT? | default false) {
            $"(ansi {fg: '${red}', attr: b})root(ansi reset)"
          }
        }

        def __prompt_container []: nothing -> any {
          if ($env.__IN_CONTAINER? | default false) {
            $"(ansi {fg: '${orange}'})ctr(ansi reset)"
          }
        }

        def __prompt_ssh []: nothing -> any {
          if ($env.SSH_CONNECTION? | is-not-empty) {
            let host = (sys host | get hostname)
            let color = if ($host =~ '^(firelink|vinheim)') { '${orange}' } else { '${green}' }
            $"(ansi {fg: $color, attr: b})@($host)(ansi reset)"
          }
        }

        def __prompt_nesting []: nothing -> any {
          let parts = [
            (if ($env.YAZI_LEVEL? | is-not-empty) { $"(ansi {fg: '${magenta}'})yazi(ansi reset)" })
            (do {
              let depth = (($env.SHLVL? | default "1" | into int) - ($env.__BASE_SHLVL? | default "1" | into int))
              if $depth > 0 { $"(ansi {fg: '${cyan}'})»($depth)(ansi reset)" }
            })
          ] | compact
          if ($parts | is-not-empty) { $parts | str join " " }
        }

        def __prompt_nix []: nothing -> any {
          let base = ($env.__BASE_NIX_PATH? | default "" | split row (char esep) | where { is-not-empty })
          let pkgs = (
            $env.PATH
            | where { $in not-in $base }
            | parse --regex "^/nix/store/[0-9a-z]{32}-(?<name>[^/]+?)(?:-(?<version>[0-9][^/-]*)(?:-[^/]+)?)?/bin/?$"
            | each {|p|
              let name = ($p.name | str replace --regex "-(un)?wrapped$" "")
              if ($p.version | is-not-empty) { $"($name):($p.version)" } else { $name }
            }
            | uniq
            | reverse
          )
          let count = ($pkgs | length)
          if $count > 3 {
            let label = if ($env.name? | is-not-empty) and ($env.name != "nix-shell") {
              $"❄ ($env.name) +($count)"
            } else {
              $"❄ ($pkgs | first 2 | str join ' ') +($count - 2)"
            }
            $"(ansi {fg: '${yellow}'})[($label)](ansi reset)"
          } else if $count > 0 {
            $"(ansi {fg: '${yellow}'})[($pkgs | str join ' ')](ansi reset)"
          } else if ($env.IN_NIX_SHELL? | is-not-empty) {
            $"(ansi {fg: '${yellow}'})[❄ nix](ansi reset)"
          }
        }

        def __prompt_shorten [path_str: string, keep_last: bool]: nothing -> string {
          let segs = ($path_str | split row "/")
          let n = ($segs | length)
          $segs
          | enumerate
          | each {|it|
            let s = $it.item
            if $s == "" or $s == "~" or ($keep_last and $it.index == ($n - 1)) {
              $s
            } else if ($s | str starts-with ".") and ($s | str length) > 1 {
              $s | str substring 0..1
            } else {
              $s | str substring 0..0
            }
          }
          | str join "/"
        }

        def __prompt_dir [cwd: path, vcs_root: any, narrow: bool]: nothing -> string {
          def relatify [p: path]: nothing -> string {
            try {
              let rel = ($p | path relative-to $nu.home-dir)
              if ($rel | is-empty) { "~" } else { $"~/($rel)" }
            } catch {
              $p
            }
          }

          let path_text = if ($vcs_root | is-empty) {
            let rel = (relatify $cwd)
            let shown = if $narrow { __prompt_shorten $rel true } else { $rel }
            $"(ansi {fg: '${accent}', attr: b})($shown)(ansi reset)"
          } else {
            let root_rel = (relatify $vcs_root | str trim --right --char "/")
            let root_parent = ($root_rel | path dirname)
            let root_name = ($root_rel | path basename)
            let parent_part = if ($root_parent | is-empty) or ($root_parent == ".") {
              ""
            } else if $root_parent == "/" {
              $"(ansi {fg: '${dim}'})/(ansi reset)"
            } else {
              let p_shown = if $narrow { __prompt_shorten $root_parent false } else { $root_parent }
              $"(ansi {fg: '${dim}'})($p_shown)/(ansi reset)"
            }
            let repo_part = $"(ansi {fg: '${accent}', attr: b})($root_name)(ansi reset)"
            let sub = ($cwd | path relative-to $vcs_root)
            let sub_part = if ($sub | is-empty) {
              ""
            } else {
              let s_shown = if $narrow { __prompt_shorten $sub true } else { $sub }
              $"(ansi {fg: '${cyan}', attr: bu})/($s_shown)(ansi reset)"
            }
            $"($parent_part)($repo_part)($sub_part)"
          }

          let url = $"file://(sys host | get hostname)($cwd)"
          let linked = ($url | ansi link --text $path_text)
          let ro = (^${testExe} -w $cwd | complete | if $in.exit_code != 0 { $" (ansi {fg: '${red}', attr: b})[ro](ansi reset)" } else { "" })
          $"($linked)($ro)"
        }

        def __prompt_k8s [cwd: path, vcs_root: any]: nothing -> any {
          let k8s_cmds = [k kubectl kubecolor k9s kubectx kubens kubeswitch helm flux]
          let k8s_markers = [Chart.yaml kustomization.yaml kustomization.yml helmfile.yaml skaffold.yaml k8s kube kubernetes manifests charts]

          let cmd_hit = (($env.__last_cmd? | default "") in $k8s_cmds)
          let dirs = ([$cwd $vcs_root] | compact | uniq)
          let dir_hit = (not $cmd_hit) and ($dirs | any {|d| $k8s_markers | any {|m| $d | path join $m | path exists } })

          if not ($cmd_hit or $dir_hit) { return }

          let kc = (
            $env.KUBECONFIG?
            | default ($nu.home-dir | path join ".kube" "config")
            | split row (char esep)
            | where { path exists }
            | get 0?
          )
          if ($kc | is-empty) { return }

          try {
            let parsed = (open --raw $kc | from yaml)
            let ctx = ($parsed.current-context? | default "")
            if ($ctx | is-empty) { return }
            let ns = ($parsed.contexts? | default [] | where name == $ctx | get 0?.context?.namespace? | default "")
            let label = if ($ns | is-not-empty) and ($ns != "default") { $"($ctx)/($ns)" } else { $ctx }
            $"(ansi {fg: '${cyan}'})☸ ($label)(ansi reset)"
          }
        }

        def __prompt_vcs [cwd: path, jj_root: any, git_root: any, narrow: bool]: nothing -> any {
          let uni_prefix = if ($cwd | str starts-with ($nu.home-dir | path join "Projects" "uni")) {
            $"(ansi {fg: '${orange}', attr: b})uni(ansi reset)"
          }

          let vcs = if ($jj_root | is-not-empty) {
            let tpl = if $narrow {
              '
                separate(
                  " ",
                  if(empty, label("empty", "(empty)")),
                  if(!empty, label("diff modified", "Δ" ++ self.diff().files().len())),
                  bookmarks.join(", "),
                  change_id.shortest(),
                  if(conflict, label("conflict", "(conflict)")),
                )
              '
            } else {
              '
                separate(
                  " ",
                  if(empty, label("empty", "(empty)")),
                  if(!empty, separate(
                    " ",
                    label("diff modified", "Δ" ++ self.diff().files().len()),
                    label("diff added", "+" ++ self.diff().stat().total_added()),
                    label("diff removed", "−" ++ self.diff().stat().total_removed()),
                  )),
                  if(
                    description.first_line() != "",
                    surround(
                      "\"",
                      "\"",
                      if(
                        description.first_line().substr(0, 24).starts_with(description.first_line()),
                        description.first_line().substr(0, 24),
                        description.first_line().substr(0, 23) ++ "…"
                      )
                    )
                  ),
                  bookmarks.join(", "),
                  change_id.shortest(),
                  if(conflict, label("conflict", "(conflict:" ++ self.conflicted_files().len() ++ ")")),
                  if(divergent, label("divergent prefix", "(divergent)")),
                )
              '
            }
            ^jj --ignore-working-copy --no-integrate-operation --quiet --color always log --no-graph --revisions @ --template $tpl | str trim
          } else if ($git_root | is-not-empty) {
            try {
              let s = gstat
              let staged = $s.idx_added_staged + $s.idx_modified_staged + $s.idx_deleted_staged + $s.idx_renamed + $s.idx_type_changed
              let dirty = $s.wt_modified + $s.wt_deleted + $s.wt_renamed + $s.wt_type_changed
              [
                $"(ansi {fg: '${magenta}', attr: b})($s.branch)(ansi reset)"
                (if $staged > 0 { $"(ansi {fg: '${green}'})+($staged)(ansi reset)" })
                (if $dirty > 0 { $"(ansi {fg: '${yellow}'})~($dirty)(ansi reset)" })
                (if $s.wt_untracked > 0 { $"(ansi {fg: '${red}'})?($s.wt_untracked)(ansi reset)" })
                (if $s.ahead > 0 { $"(ansi {fg: '${cyan}'})↑($s.ahead)(ansi reset)" })
                (if $s.behind > 0 { $"(ansi {fg: '${cyan}'})↓($s.behind)(ansi reset)" })
                (if $s.stashes > 0 { $"(ansi {fg: '${magenta}'})≡($s.stashes)(ansi reset)" })
                (if $s.conflicts > 0 { $"(ansi {fg: '${red}', attr: b})\(conflict:($s.conflicts)\)(ansi reset)" })
              ] | compact | str join " "
            }
          }

          let parts = ([$uni_prefix $vcs] | compact | where { is-not-empty })
          if ($parts | is-not-empty) { $parts | str join $"(ansi {fg: '${muted}'}) · (ansi reset)" }
        }

        def __prompt_jobs []: nothing -> any {
          let n = (job list | length)
          if $n > 0 {
            $"(ansi {fg: '${cyan}'})⚙ ($n)(ansi reset)"
          }
        }

        $env.PROMPT_COMMAND = {||
          let cwd = pwd
          let cols = (try { (term size).columns } catch { 120 })
          let narrow = ($cols > 0 and $cols < 90)
          let ancestors = (__prompt_ancestors $cwd)
          let jj_root = ($ancestors | where { path join ".jj" | path exists } | get 0?)
          let git_root = if ($jj_root | is-empty) {
            $ancestors | where { path join ".git" | path exists } | get 0?
          }
          let vcs_root = ($jj_root | default $git_root)

          let line = ([
            (__prompt_root)
            (__prompt_ssh)
            (__prompt_container)
            (__prompt_nesting)
            (__prompt_nix)
            (__prompt_dir $cwd $vcs_root $narrow)
            (__prompt_k8s $cwd $vcs_root)
          ] | compact | where { is-not-empty } | str join "  ")

          let fc = (__prompt_frame_color)
          $"(ansi {fg: $fc})╭─(ansi reset) ($line)\n"
        }

        $env.PROMPT_COMMAND_RIGHT = {||
          let cwd = pwd
          let cols = (try { (term size).columns } catch { 120 })
          let narrow = ($cols > 0 and $cols < 90)
          let ancestors = (__prompt_ancestors $cwd)
          let jj_root = ($ancestors | where { path join ".jj" | path exists } | get 0?)
          let git_root = if ($jj_root | is-empty) {
            $ancestors | where { path join ".git" | path exists } | get 0?
          }

          let parts = ([
            (__prompt_vcs $cwd $jj_root $git_root $narrow)
            (__prompt_jobs)
          ] | compact | where { is-not-empty })

          if ($parts | is-not-empty) {
            $parts | str join $"(ansi {fg: '${muted}'}) • (ansi reset)"
          } else {
            ""
          }
        }

        $env.PROMPT_INDICATOR = {||
          let code = ($ans.exit_code? | default ($env.LAST_EXIT_CODE? | default 0))
          let fc = (__prompt_frame_color)
          let arrow = if $code == 0 { $"(ansi {fg: '${green}'})❯(ansi reset)" } else { $"(ansi {fg: '${red}'})❯(ansi reset)" }
          $"(ansi {fg: $fc})╰(ansi reset)($arrow) "
        }
        $env.PROMPT_INDICATOR_VI_INSERT = $env.PROMPT_INDICATOR
        $env.PROMPT_INDICATOR_VI_NORMAL = {||
          let fc = (__prompt_frame_color)
          $"(ansi {fg: $fc})╰(ansi reset)(ansi {fg: '${dim}'})❮(ansi reset) "
        }
        $env.PROMPT_MULTILINE_INDICATOR = {|| $"(ansi {fg: (__prompt_frame_color)})│ (ansi reset)" }

        # Clean transient collapse: after Enter, shows optional SSH/k8s tag + `❯ ` on left, timestamp on right
        $env.TRANSIENT_PROMPT_COMMAND = {||
          let cwd = pwd
          let ancestors = (__prompt_ancestors $cwd)
          let vcs_root = (
            $ancestors
            | where {|d| ($d | path join ".jj" | path exists) or ($d | path join ".git" | path exists) }
            | get 0?
          )
          let tags = ([
            (__prompt_root)
            (__prompt_ssh)
            (__prompt_k8s $cwd $vcs_root)
          ] | compact | where { is-not-empty })
          if ($tags | is-not-empty) {
            $"($tags | str join ' ') "
          } else {
            ""
          }
        }
        $env.TRANSIENT_PROMPT_COMMAND_RIGHT = {||
          $"(ansi {fg: '${muted}'})(date now | format date '%H:%M:%S')(ansi reset)"
        }
        $env.TRANSIENT_PROMPT_INDICATOR = $"(ansi {fg: '${muted}'})❯(ansi reset) "
        $env.TRANSIENT_PROMPT_INDICATOR_VI_INSERT = $env.TRANSIENT_PROMPT_INDICATOR
        $env.TRANSIENT_PROMPT_INDICATOR_VI_NORMAL = $env.TRANSIENT_PROMPT_INDICATOR
        $env.TRANSIENT_PROMPT_MULTILINE_INDICATOR = "  "
      '';
    in
    {
      home.shell.enableNushellIntegration = true;
      programs.nushell = {
        enable = true;

        settings = {
          show_banner = false;
          edit_mode = "helix";
          use_kitty_protocol = true;
          shell_integration.osc9_9 = true;
          rm.always_trash = true;
          highlight_resolved_externals = true;
          buffer_editor = [
            "hx"
            "{file}:{line}:{col}"
          ];
          history = {
            file_format = "sqlite";
            max_size = 1000000;
          };
          completions.algorithm = "fuzzy";
          table = {
            mode = "rounded";
            index_mode = "auto";
            header_on_separator = true;
            footer_inheritance = true;
          };
          cursor_shape = {
            helix_insert = "line";
            helix_normal = "block";
            helix_select = "underscore";
          };
          abbreviations = {
            e = "^$env.EDITOR";
            k = "kubectl";
            la = "ls --all";
            ll = "ls --long";
            lla = "ls --long --all";
            cp = "cp --recursive --verbose --progress";
            mv = "mv --verbose";
            rm = "rm --recursive --verbose";
            tree = "^eza --tree --git-ignore --group-directories-first --icons=auto";
            pstree = "pstree -g 3";
          };
        };
        extraEnv = ''
          $env.KUBECONFIG = ($env.HOME + "/.kube/ykube.kubeconfig")
        '';

        extraConfig = lib.mkMerge [
          ''
            source ${promptNu}

            $env.config.max_last_result_size = 10mb

            # Helix-mode selection highlight (Gruvbox orange so visual/select mode pops clearly)
            $env.config.color_config.selection = { bg: "${theme.base09}", fg: "${theme.base00}", attr: "normal" }
            $env.config.color_config.selection_cursor = { bg: "${theme.base09}", fg: "${theme.base00}", attr: "bold" }

            # Green/red booleans and live-colored hex strings (#RRGGBB / 0xRRGGBB) in tables
            $env.config.color_config.bool = {||
              if $in { "light_green_bold" } else { "light_red_bold" }
            }
            $env.config.color_config.string = {||
              if $in =~ "^(#|0x)[a-fA-F0-9]{6}$" {
                $in | str replace "0x" "#"
              } else {
                "${theme.base04}"
              }
            }

            # IDE-style completion popup menu
            $env.config.menus ++= [{
              name: completion_menu
              only_buffer_difference: false
              marker: "❯ "
              type: {
                layout: ide
                max_completion_width: 120
                max_completion_height: 20
                border: false
                correct_cursor_pos: true
              }
              style: {
                text: white
                selected_text: white_reverse
                match_text: { attr: underline }
                selected_match_text: { attr: [ underline reverse ] }
              }
            }]

            def __bash_escape [] {
              commandline edit --replace --accept $"bash -c r#'(commandline)'#"
            }
            $env.config.keybindings ++= [{
              name: bash_escape
              modifier: control
              keycode: char_b
              mode: [helix_insert helix_normal helix_select vi_insert vi_normal emacs]
              event: {send: executehostcommand, cmd: "__bash_escape"}
            }]

            # Instant nix run (`> pkg args...`) & nix shell (`< pkg1 pkg2`) against pinned nixpkgs
            def __nix_ref []: string -> string {
              if ($in | str contains "#") or ($in | str contains ":") {
                $in
              } else {
                "path:${inputs.nixpkgs}#" + $in
              }
            }

            def --wrapped > [program: string, ...arguments] {
              nix run ($program | __nix_ref) -- ...$arguments
            }

            def --wrapped < [...packages: string] {
              nix shell ...($packages | each { __nix_ref }) --command $nu.current-exe
            }
          ''
          (lib.mkOrder 2000 ''
            # Television's upstream completion.nu only binds vi/emacs modes; enable Ctrl+T in helix mode too
            $env.config.keybindings = ($env.config.keybindings | each {|kb|
              if $kb.name? == "tv_completion" {
                $kb | update mode [helix_insert helix_normal helix_select vi_insert vi_normal emacs]
              } else {
                $kb
              }
            })
          '')
        ];

        loadSessionVariables = true;

        plugins = with pkgs.nushellPlugins; [
          formats
          gstat
        ];

        shellAliases = {
          gitui = "lazygit";
          nix-shell = "nix-shell --command nu";
        };
      };

      home.packages = with pkgs; [
        pstree
        rmtrash
        trash-cli
      ];
    };
}
