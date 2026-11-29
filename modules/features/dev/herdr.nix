{self, ...}: {
  flake.nixosModules.dev.imports = [self.nixosModules.herdr];

  flake.nixosModules.herdr = {...}: {
    home-manager.sharedModules = [self.homeModules.herdr];
  };

  flake.homeModules.herdr = {pkgs, ...}: {
    # herdr-desktop: the GUI app (ships its own .desktop entry + icon)
    # herdr-core: the `hc` backend the desktop app talks to
    home.packages = with pkgs; [
      herdr-desktop
      herdr-core
    ];

    # TUI agent multiplexer + config.toml (https://herdr.dev/docs/configuration/)
    programs.herdr = {
      enable = true;
      # set to true if you want to tweak settings from inside herdr too
      mutableSettings = false;
      settings = {
        onboarding = false;
        terminal = {
          default_shell = "nu";
          new_cwd = "follow";
        };
        keys.prefix = "ctrl+space";
        # ui.sidebar_width = 32;
      };
    };
  };
}
