{self, ...}: {
  flake.nixosModules.apps.imports = [self.nixosModules.element];

  flake.nixosModules.element = {pkgs, ...}: {
    environment.systemPackages = [pkgs.element-desktop];
  };
}
