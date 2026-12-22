{self, ...}: {
  flake.nixosModules.shell.imports = [self.nixosModules.bash];

  flake.nixosModules.bash = {...}: {
    programs.bash = {
      enable = true;
    };

    home-manager.sharedModules = [self.homeModules.bash];
  };

  flake.homeModules.bash = {
    lib,
    osConfig,
    ...
  }: {
    home.shell.enableBashIntegration = true;
    programs.bash = {
      enable = true;

      historySize = 100000;
      historyFileSize = 100000;

      shellAliases =
        {
          gitui = "lazygit";
        }
        # kitty's ssh kitten copies its terminfo to the remote host
        // lib.optionalAttrs (osConfig.preferences.terminal == "kitty") {
          ssh = "kitten ssh";
        };
    };
  };
}
