{self, ...}: {
  flake.nixosModules.desktop.imports = [self.nixosModules.bluetooth];

  flake.nixosModules.bluetooth = {config, ...}: {
    preferences.keymap."Mod+Alt+B" = "${config.preferences.terminal} -e bluetuith";

    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
    };

    services.blueman.enable = true;
    hardware.xpadneo.enable = false;

    home-manager.sharedModules = [self.homeModules.bluetooth];
  };

  flake.homeModules.bluetooth = {...}: {
    programs = {
      bluetuith = {
        enable = true;
      };
    };
  };
}
