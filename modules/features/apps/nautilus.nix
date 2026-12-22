{self, ...}: {
  flake.nixosModules.apps.imports = [self.nixosModules.nautilus];

  flake.nixosModules.nautilus = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      nautilus
      sushi
    ];

    services.gvfs.enable = true;
    services.tumbler.enable = true;
    programs.dconf.enable = true;

    home-manager.sharedModules = [self.homeModules.nautilus];
  };

  flake.homeModules.nautilus = {pkgs, ...}: {
    home.packages = with pkgs; [
      file-roller
      p7zip
      unrar
    ];
  };
}
