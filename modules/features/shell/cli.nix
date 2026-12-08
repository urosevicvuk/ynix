{ self, ... }: {
  flake.nixosModules.shell.imports = [ self.nixosModules.cli ];

  flake.nixosModules.cli = { ... }: {
    home-manager.sharedModules = [ self.homeModules.cli ];
  };

  flake.homeModules.cli = { pkgs, ... }: {
    programs.ripgrep.enable = true;
    programs.fd.enable = true;
    programs.bat.enable = true;

    # Rust-native daily CLI suite (replaces legacy GNU/bash glue).
    home.packages = with pkgs; [
      ast-grep # structural code search & rewrite
      difftastic # AST-aware structural diffs (also wired into jj)
      dust # disk usage analyzer
      hyperfine # CLI benchmarking
      jaq # Rust jq clone
      just # command runner (paired with Nushell in templates)
      procs # modern ps
      sd # modern sed
      taplo # TOML formatter & CLI
      tokei # fast codebase stats
      xh # fast HTTP client
    ];
  };
}
