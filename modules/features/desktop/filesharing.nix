{self, ...}: {
  flake.nixosModules.desktop.imports = [self.nixosModules.filesharing];

  flake.nixosModules.filesharing = {...}: {
    preferences.autostart = ["kdeconnect-indicator"];

    programs = {
      kdeconnect.enable = true;
      localsend.enable = true;
    };
  };
}
