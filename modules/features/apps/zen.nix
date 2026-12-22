{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.apps.imports = [self.nixosModules.zen];

  flake.nixosModules.zen = {pkgs, ...}: let
    zen = inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default;
  in {
    preferences.autostart = [zen];
    preferences.keymap."Mod+Alt+Z" = zen;

    home-manager.sharedModules = [self.homeModules.zen];
  };

  flake.homeModules.zen = {pkgs, ...}: {
    imports = [
      inputs.zen-browser.homeModules.beta
    ];

    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;
    };

    stylix.targets.zen-browser.enable = false;
  };
}
