{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.apps.imports = [self.nixosModules.helium];

  flake.nixosModules.helium = {pkgs, ...}: {
    preferences.keymap."Mod+Alt+H" = inputs.helium-browser.packages.${pkgs.stdenv.hostPlatform.system}.default;

    home-manager.sharedModules = [self.homeModules.helium];
  };

  flake.homeModules.helium = {pkgs, ...}: {
    home.packages = [
      inputs.helium-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
